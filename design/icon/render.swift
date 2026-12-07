// CleanerSharing app icon + logo. Regenerate with: swift design/icon/render.swift [output-dir]
// Sibling of CleanerShot's and CleanerEdit's icons: same squircle, lighting, white strokes, one glass pane, one glossy accent.
// Writes AppIcon.icns, preview.png, logo.png and logo@2x.png next to this script (or into output-dir).
// Draws in a 1024-unit space (y down), body 824x824 per Apple's macOS icon grid.
import AppKit
import SwiftUI
import UniformTypeIdentifiers

let srgb = CGColorSpace(name: CGColorSpace.sRGB)!

func rgb(_ hex: UInt32, _ a: CGFloat = 1) -> CGColor {
    CGColor(colorSpace: srgb, components: [
        CGFloat((hex >> 16) & 0xFF) / 255, CGFloat((hex >> 8) & 0xFF) / 255, CGFloat(hex & 0xFF) / 255, a,
    ])!
}

func gradient(_ stops: [(CGFloat, CGColor)]) -> CGGradient {
    CGGradient(colorsSpace: srgb, colors: stops.map(\.1) as CFArray, locations: stops.map(\.0))!
}

func squircle(_ rect: CGRect, _ radius: CGFloat) -> CGPath {
    RoundedRectangle(cornerRadius: radius, style: .continuous).path(in: rect).cgPath
}

extension CGContext {
    func scoped(_ body: () -> Void) { saveGState(); body(); restoreGState() }

    func linear(_ g: CGGradient, _ a: CGPoint, _ b: CGPoint) {
        drawLinearGradient(g, start: a, end: b, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
    }

    func radial(_ g: CGGradient, _ c: CGPoint, _ r: CGFloat) {
        drawRadialGradient(g, startCenter: c, startRadius: 0, endCenter: c, endRadius: r, options: [.drawsAfterEndLocation])
    }
}

func render(_ px: Int) -> CGImage {
    let ctx = CGContext(data: nil, width: px, height: px, bitsPerComponent: 8, bytesPerRow: 0, space: srgb,
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    let s = CGFloat(px) / 1024
    ctx.translateBy(x: 0, y: CGFloat(px))
    ctx.scaleBy(x: s, y: -s)
    func shadow(_ dy: CGFloat, _ blur: CGFloat, _ alpha: CGFloat) {
        ctx.setShadow(offset: CGSize(width: 0, height: -dy * s), blur: blur * s, color: rgb(0x000000, alpha))
    }

    let small = px <= 32       // 16 and 32 px: bolder glyph, no fine detail
    let body = CGRect(x: 100, y: 100, width: 824, height: 824)
    let shape = squircle(body, 185.4)

    // Standard macOS icon drop shadow.
    ctx.scoped {
        shadow(10, 22, 0.32)
        ctx.addPath(shape); ctx.setFillColor(rgb(0x0B7A5E)); ctx.fillPath()
    }

    // Body: teal -> emerald -> lime, with a soft top-left glow and bottom shade.
    ctx.scoped {
        ctx.addPath(shape); ctx.clip()
        ctx.linear(gradient([(0, rgb(0x0AA6A6)), (0.5, rgb(0x12B56A)), (1, rgb(0x9AD62A))]),
                   CGPoint(x: 140, y: 100), CGPoint(x: 884, y: 924))
        ctx.radial(gradient([(0, rgb(0xFFFFFF, 0.30)), (1, rgb(0xFFFFFF, 0))]), CGPoint(x: 260, y: 130), 620)
        ctx.linear(gradient([(0, rgb(0x04352E, 0)), (1, rgb(0x04352E, 0.28))]),
                   CGPoint(x: 0, y: 560), CGPoint(x: 0, y: 924))
        // Glass rim light.
        ctx.addPath(shape); ctx.setLineWidth(small ? 20 : 9); ctx.replacePathWithStrokedPath(); ctx.clip()
        ctx.linear(gradient([(0, rgb(0xFFFFFF, 0.7)), (0.45, rgb(0xFFFFFF, 0.06)), (1, rgb(0xFFFFFF, 0.3))]),
                   CGPoint(x: 0, y: 100), CGPoint(x: 0, y: 924))
    }

    // A very wide screen (white outline), the zone marked on it (orange), and the mirror window lifted off it (glass).
    let lw: CGFloat = small ? 96 : 64
    let screen = small ? CGRect(x: 208, y: 322, width: 608, height: 380) : CGRect(x: 232, y: 478, width: 560, height: 220)
    let zone = small ? CGRect(x: 512, y: 406, width: 220, height: 212) : CGRect(x: 554, y: 530, width: 186, height: 116)
    let zoneRadius: CGFloat = small ? 44 : 34

    // Floating glass pane: the mirror window, the zone at a readable size.
    if !small {
        let rect = CGRect(x: 506, y: 220, width: 318, height: 198)
        let pane = squircle(rect, 50)
        ctx.scoped {   // shadow only, under a translucent sheet
            ctx.addRect(CGRect(x: 0, y: 0, width: 1024, height: 1024)); ctx.addPath(pane); ctx.clip(using: .evenOdd)
            shadow(16, 36, 0.3)
            ctx.addPath(pane); ctx.setFillColor(rgb(0x000000)); ctx.fillPath()
        }
        ctx.scoped {
            ctx.addPath(pane); ctx.clip()
            ctx.linear(gradient([(0, rgb(0xFFFFFF, 0.42)), (1, rgb(0xFFFFFF, 0.10))]),
                       CGPoint(x: rect.minX, y: rect.minY), CGPoint(x: rect.maxX, y: rect.maxY))
            ctx.addPath(pane); ctx.setLineWidth(8); ctx.replacePathWithStrokedPath(); ctx.clip()
            ctx.linear(gradient([(0, rgb(0xFFFFFF, 0.95)), (0.6, rgb(0xFFFFFF, 0.15)), (1, rgb(0xFFFFFF, 0.45))]),
                       CGPoint(x: 0, y: rect.minY), CGPoint(x: 0, y: rect.maxY))
        }
    }

    ctx.scoped {
        shadow(small ? 0 : 10, small ? 0 : 22, 0.28)
        ctx.setStrokeColor(rgb(0xFFFFFF))
        ctx.addPath(squircle(screen, small ? 110 : 70))
        if !small {   // stand: neck, then foot
            ctx.move(to: CGPoint(x: 512, y: screen.maxY)); ctx.addLine(to: CGPoint(x: 512, y: 776))
        }
        ctx.setLineWidth(lw); ctx.strokePath()
        if !small {
            ctx.move(to: CGPoint(x: 422, y: 776)); ctx.addLine(to: CGPoint(x: 602, y: 776))
            ctx.setLineWidth(48); ctx.setLineCap(.round); ctx.strokePath()
        }
    }

    // The zone: glossy orange block (the app's orange outline, and CleanerEdit's orange, as the accent).
    let block = squircle(zone, zoneRadius)
    ctx.scoped {
        shadow(small ? 0 : 12, small ? 0 : 24, 0.35)
        ctx.addPath(block); ctx.setFillColor(rgb(0xFF8A1E)); ctx.fillPath()
    }
    ctx.scoped {
        ctx.addPath(block); ctx.clip()
        ctx.linear(gradient([(0, rgb(0xFFB02E)), (1, rgb(0xF9660F))]),
                   CGPoint(x: 0, y: zone.minY), CGPoint(x: 0, y: zone.maxY))
        if !small {
            // Specular highlight + rim.
            ctx.scoped {
                let hl = zone.insetBy(dx: 12, dy: 10)
                ctx.addPath(squircle(CGRect(x: hl.minX, y: hl.minY, width: hl.width, height: 50), 22)); ctx.clip()
                ctx.linear(gradient([(0, rgb(0xFFFFFF, 0.6)), (1, rgb(0xFFFFFF, 0))]),
                           CGPoint(x: 0, y: hl.minY), CGPoint(x: 0, y: hl.minY + 50))
            }
            ctx.addPath(block); ctx.setLineWidth(8); ctx.replacePathWithStrokedPath(); ctx.clip()
            ctx.linear(gradient([(0, rgb(0xFFFFFF, 0.55)), (0.5, rgb(0xFFFFFF, 0)), (1, rgb(0xFFFFFF, 0.25))]),
                       CGPoint(x: 0, y: zone.minY), CGPoint(x: 0, y: zone.maxY))
        }
    }
    return ctx.makeImage()!
}

func write(_ image: CGImage, _ url: URL) {
    let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(dest, image, nil)
    precondition(CGImageDestinationFinalize(dest), "failed to write \(url.path)")
}

let here = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
let out = CommandLine.arguments.count > 1 ? URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true) : here
let fm = FileManager.default
try fm.createDirectory(at: out, withIntermediateDirectories: true)

// The app has no asset catalog: build AppIcon.icns from a temporary iconset; scripts/bundle.sh copies it.
let iconset = fm.temporaryDirectory.appendingPathComponent("CleanerSharing-\(getpid())/AppIcon.iconset")
try fm.createDirectory(at: iconset, withIntermediateDirectories: true)
defer { try? fm.removeItem(at: iconset.deletingLastPathComponent()) }
for pt in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        write(render(pt * scale), iconset.appendingPathComponent("icon_\(pt)x\(pt)\(scale == 2 ? "@2x" : "").png"))
    }
}
let icns = out.appendingPathComponent("AppIcon.icns")
let iconutil = Process()
iconutil.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
iconutil.arguments = ["-c", "icns", "-o", icns.path, iconset.path]
try iconutil.run()
iconutil.waitUntilExit()
precondition(iconutil.terminationStatus == 0, "iconutil failed")

write(render(1024), out.appendingPathComponent("preview.png"))
// In-app logo (README, About window): 256 pt at 1x and 2x.
write(render(256), out.appendingPathComponent("logo.png"))
write(render(512), out.appendingPathComponent("logo@2x.png"))
print("Wrote AppIcon.icns, preview.png, logo.png and logo@2x.png to \(out.path)")
