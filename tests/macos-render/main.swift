// Offscreen CoreGraphics render of fixed shiba poses (no window, no clock) for golden checks.
//   swiftc -O -target arm64-apple-macos11.0 main.swift CatPhysics.swift CatRenderer.swift \
//       -framework AppKit -framework CoreGraphics -framework QuartzCore -framework IOKit -framework CoreAudio \
//       -framework ApplicationServices -o shiba_render
//   ./shiba_render OUT_DIR            -> shibaRed-<pose>.png / shibaBlack-<pose>.png, 19 poses x 2 coats
// Built and run by scripts/check-shiba-macos.sh; the two sources are sed-shimmed into a scratch
// directory there (CatSettings.shared -> RenderSettings.shared, private(set) stripped).
import AppKit
import CoreGraphics

final class RenderSettings {
    static let shared = RenderSettings()
    var coatTheme: CatCoatTheme = .shibaRed
    var eyeTheme: EyeColorTheme = .warmAmber
    var keyboardTheme: KeyboardTheme = .classicMilk
    var activeKeyboardSkin: KeyboardSkinSpec { KeyboardSkinSpec.builtIn(keyboardTheme) }
    var showKeyLegends = false
    var overrideSkin: SkinSpec?
    var activeSkin: SkinSpec { overrideSkin ?? SkinSpec.builtIn(coatTheme) }
    let showKeyBadges = false
    let keyboardMarquee = false
    let obsCaptureMode = 0
    let flipHorizontal = false
    let rotationDeg: CGFloat = 0
    let whiteOutline = true
    let overrideSkinIris = false
    let isEditMode = false
    let isEnglish = false
    var scale: CGFloat = 1.0
}

struct Pose { let name: String; let state: Int; let variant: Int }

static let kPoses: [Pose] = {
    var v: [Pose] = [
        ("idle", 0, 0), ("turnL", 1, 0), ("turnR", 2, 0), ("mouseTypeFoot", 3, 0), ("sleep", 4, 0),
        ("petHead", 5, 0), ("petBody", 6, 0), ("hunt", 7, 0), ("reach", 8, 0), ("reachIdle", 9, 0), ("typing", 10, 0),
    ]
    let ext = ["x1", "x2", "x3", "x4", "x5", "x6", "x7", "x8"]
    for i in 1...8 { v.append((ext[i - 1], 8, i)) }
    return v
}()

func applyPose(_ p: inout CatPhysics, _ state: Int, _ variant: Int) {
    p.time = 0.7
    p.tailPhase = 0.9
    switch state {
    case 1: p.headYaw.value = -1; p.headPitch.value = -0.65; p.headTilt.value = -0.13; break
    case 2: p.headYaw.value = 1; p.headPitch.value = 0.65; p.headTilt.value = 0.13; break
    case 3:
        p.leftPaw.x.value = 78; p.leftPaw.y.value = 252; p.leftPawOnMouse = true
        p.rightPaw.x.value = 240; p.rightPaw.y.value = 268; p.rightPawTyping = true
        p.hindFootActive.value = 1; p.hindFoot.x.value = 164; p.hindFoot.y.value = 270
        p.bodyTilt.value = 0.12; p.bodySquash.value = 0.90; p.tailPhase = 2; break
    case 4: p.sleepiness = 1; p.earFold.value = 0.25; break
    case 5: p.petHeadIntensity = 0.8; p.earFold.value = 0.6; break
    case 6: p.petBodyIntensity = 0.8; break
    case 7: p.huntIntensity.value = 1; p.pupilScale.value = 1.12; p.eyeGaze.x.value = 0.7; p.eyeGaze.y.value = -0.4; break
    case 8, 9:
        p.headYaw.value = -0.65; p.headPitch.value = 0.2; p.headTilt.value = -0.08
        if variant > 0 {
            p.headYaw.value = variant % 2 == 0 ? -1 : 1
            p.headPitch.value = variant % 4 < 2 ? -1 : 1
            p.headTilt.value = variant % 2 == 0 ? -0.18 : 0.18
            p.bodyTilt.value = variant % 2 == 0 ? -0.15 : 0.15
            p.bodySquash.value = variant % 4 < 2 ? 0.85 : 1.08
            p.headOffsetY.value = 14
        }
        if state == 8 {
            p.leftPaw.x.value = 78; p.leftPaw.y.value = 252; p.leftPawOnMouse = true
            if variant > 3 { p.rightPaw.x.value = 240; p.rightPaw.y.value = 262; p.rightPawTyping = true }
        }
        break
    case 10: // typing with both paws, ears twitched, mid-wag tail
        p.leftPaw.x.value = 150; p.leftPaw.y.value = 262; p.leftPawTyping = true
        p.rightPaw.x.value = 226; p.rightPaw.y.value = 258; p.rightPawTyping = true
        p.earTwitch.value = 0.8; p.headTilt.value = 0.06; p.bodySquash.value = 0.95; p.tailPhase = 3.6; break
    default: break
    }
}

func renderTo(_ path: String, _ physics: CatPhysics) {
    let ctx = CGContext(data: nil, width: 720, height: 640, bitsPerComponent: 8, bytesPerRow: 0,
                       space: CGColorSpaceCreateDeviceRGB(),
                       bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    CatRenderer.draw(in: ctx, physics: physics, showPermissionPill: false, isPreview: true)
    let rep = NSBitmapImageRep(cgImage: ctx.makeImage()!)
    guard let data = rep.representation(using: .png) else { return }
    try? data.write(to: URL(fileURLWithPath: path))
}

let args = CommandLine.arguments
guard args.count >= 2 else { print("usage: \(args[0]) OUT_DIR"); exit(2) }
let out = args[1]
guard let fm = FileManager.default.createDirectory(atPath: out, withIntermediateDirectories: true, error: nil) else {
    print("cannot create \(out)"); exit(1)
}
var frames = 0
for coat in [CatCoatTheme.shibaRed, CatCoatTheme.shibaBlack] {
    RenderSettings.shared.coatTheme = coat
    for pose in kPoses {
        var p = CatPhysics()
        applyPose(&p, pose.state, pose.variant)
        let name = pose.name.isEmpty ? "x" : pose.name
        let prefix = coat == .shibaRed ? "shibaRed" : "shibaBlack"
        renderTo("\(out)/\(prefix)-\(name).png", p)
        frames += 1
    }
}
print("rendered \(frames) shiba frames")
exit(0)
