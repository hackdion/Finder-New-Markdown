// Draw the app icon at each macOS size, and the two resolutions of the DMG background.
import AppKit

let output = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
let iconSet = output.appendingPathComponent("AppIcon.iconset", isDirectory: true)
try FileManager.default.createDirectory(at: iconSet, withIntermediateDirectories: true)

func rgb(_ red: CGFloat, _ green: CGFloat, _ blue: CGFloat) -> NSColor {
    NSColor(srgbRed: red / 255, green: green / 255, blue: blue / 255, alpha: 1)
}

func render(_ url: URL, width: Int, height: Int, scale: CGFloat, draw: () -> Void) throws {
    let image = NSBitmapImageRep(bitmapDataPlanes: nil,
        pixelsWide: Int(CGFloat(width) * scale), pixelsHigh: Int(CGFloat(height) * scale),
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
        colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: image)
    NSGraphicsContext.current!.cgContext.scaleBy(x: scale, y: scale)
    draw()
    NSGraphicsContext.restoreGraphicsState()
    try image.representation(using: .png, properties: [:])!.write(to: url)
}

func line(_ points: [NSPoint], width: CGFloat, color: NSColor) {
    let path = NSBezierPath()
    path.move(to: points[0])
    points.dropFirst().forEach { path.line(to: $0) }
    path.lineWidth = width
    path.lineCapStyle = .round
    path.lineJoinStyle = .round
    color.setStroke()
    path.stroke()
}

func icon() {
    let tile = NSBezierPath(roundedRect: NSRect(x: 100, y: 100, width: 824, height: 824),
                            xRadius: 188, yRadius: 188)
    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow()
    shadow.shadowBlurRadius = 24
    shadow.shadowOffset = NSSize(width: 0, height: -12)
    shadow.shadowColor = NSColor.black.withAlphaComponent(0.25)
    shadow.set()
    rgb(28, 84, 204).setFill()
    tile.fill()
    NSGraphicsContext.restoreGraphicsState()
    NSGradient(starting: rgb(29, 70, 191), ending: rgb(55, 186, 255))!.draw(in: tile, angle: 75)

    let page = NSBezierPath(roundedRect: NSRect(x: 274, y: 240, width: 444, height: 556),
                           xRadius: 48, yRadius: 48)
    NSColor.white.setFill()
    page.fill()
    let ink = rgb(26, 87, 197)
    line([.init(x: 371, y: 447), .init(x: 371, y: 625), .init(x: 496, y: 489),
          .init(x: 621, y: 625), .init(x: 621, y: 447)], width: 57, color: ink)
    line([.init(x: 372, y: 351), .init(x: 517, y: 351)], width: 32, color: rgb(160, 202, 255))
    let circle = NSBezierPath(ovalIn: NSRect(x: 562, y: 188, width: 264, height: 264))
    rgb(12, 49, 128).setFill()
    circle.fill()
    line([.init(x: 633, y: 320), .init(x: 755, y: 320)], width: 34, color: .white)
    line([.init(x: 694, y: 259), .init(x: 694, y: 381)], width: 34, color: .white)
}

for side in [16, 32, 128, 256, 512] {
    for factor in [1, 2] {
        let name = "icon_\(side)x\(side)" + (factor == 2 ? "@2x" : "") + ".png"
        try render(iconSet.appendingPathComponent(name), width: 1024, height: 1024,
                   scale: CGFloat(side * factor) / 1024, draw: icon)
    }
}

if CommandLine.arguments.count > 2 {
    let isPreview = CommandLine.arguments[2] == "preview"
    func label(_ text: String, at y: CGFloat, size: CGFloat, bold: Bool = false) {
        let style: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: size, weight: bold ? .semibold : .regular),
            .foregroundColor: bold ? rgb(19, 50, 108) : rgb(64, 88, 126)
        ]
        let title = NSAttributedString(string: text, attributes: style)
        title.draw(at: .init(x: (620 - title.size().width) / 2, y: y))
    }
    for factor in [1, 2] {
        let url = output.appendingPathComponent(factor == 1 ? "Install.png" : "Install@2x.png")
        try render(url, width: 620, height: 360, scale: CGFloat(factor)) {
            let rect = NSRect(x: 0, y: 0, width: 620, height: 360)
            NSGradient(starting: rgb(251, 253, 255), ending: rgb(225, 239, 255))!.draw(in: rect, angle: 90)
            label("将应用拖到「应用程序」", at: 290, size: 24, bold: true)
            label("安装后打开应用，按提示启用访达扩展", at: 259, size: 15)
            let blue = rgb(36, 105, 219)
            line([.init(x: 266, y: 172), .init(x: 351, y: 172)], width: 6, color: blue)
            line([.init(x: 332, y: 191), .init(x: 351, y: 172), .init(x: 332, y: 153)], width: 6, color: blue)
            label(isPreview ? "测试版尚未通过 Apple 公证  ·  安装说明见 GitHub 发布页" :
                  "打开本地文件夹，在空白处右键选择「新建 Markdown 文档」", at: 24, size: 13)
        }
    }
}
