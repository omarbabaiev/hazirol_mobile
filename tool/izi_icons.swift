// Run from repository root with swift tool/izi_icons.swift
import AppKit

let res = "android/app/src/main/res/"
let ios = "ios/Runner/Assets.xcassets/"
let dir = "assets/branding/orange/"
func render(_ path: String, _ n: Int, _ style: String, _ ratio: CGFloat = 1) {
  let h = style == "word" ? n / 4 : n
  let opaque = ["light", "dark", "tint"].contains(style)
  let b = NSBitmapImageRep(
    bitmapDataPlanes: nil, pixelsWide: n, pixelsHigh: h, bitsPerSample: 8, samplesPerPixel: 4,
    hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
  NSGraphicsContext.saveGraphicsState()
  NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: b)!
  let c = NSGraphicsContext.current!.cgContext
  func color(_ x: Int) -> NSColor {
    NSColor(
      srgbRed: CGFloat(x >> 16) / 255, green: CGFloat(x >> 8 & 255) / 255,
      blue: CGFloat(x & 255) / 255, alpha: 1)
  }
  let mono = style == "mono"
  let tint = style == "tint"
  let ink = mono ? 0xffffff : tint ? 0x202020 : 0x432029
  func paint(_ x: Int) { color(x).set() }
  if opaque {
    paint(tint ? 0x797979 : style == "dark" ? 0xb74911 : 0xff8d22)
    c.fill(CGRect(x: 0, y: 0, width: n, height: h))
  }
  if style == "word" {
    let d = NSFont.systemFont(ofSize: CGFloat(n) * 0.268, weight: .black).fontDescriptor.withDesign(
      .rounded)!
    let s = NSAttributedString(
      string: "hazır ol",
      attributes: [
        .font: NSFont(descriptor: d, size: 0)!, .foregroundColor: NSColor.white,
        .kern: -CGFloat(n) * 0.009,
      ])
    s.draw(at: NSPoint(x: (CGFloat(n) - s.size().width) / 2, y: (CGFloat(h) - s.size().height) / 2))
  } else {
    c.translateBy(x: CGFloat(n) / 2, y: CGFloat(h) / 2)
    let scale = CGFloat(n) * ratio / 300
    c.scaleBy(x: scale, y: -scale)
    c.setLineCap(.round)
    func oval(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ col: Int) {
      paint(col)
      c.fillEllipse(in: CGRect(x: x - w / 2, y: y - h / 2, width: w, height: h))
    }
    func arc(
      _ x: CGFloat, _ y: CGFloat, _ a: CGFloat, _ b: CGFloat, _ u: CGFloat, _ v: CGFloat,
      _ width: CGFloat
    ) {
      paint(ink)
      c.setLineWidth(width)
      c.move(to: .init(x: x, y: y))
      c.addQuadCurve(to: .init(x: u, y: v), control: .init(x: a, y: b))
      c.strokePath()
    }
    if !mono {
      paint(tint ? 0xdadada : 0xfff2d9)
      c.move(to: .init(x: -148, y: 45))
      c.addCurve(
        to: .init(x: 0, y: 23), control1: .init(x: -80, y: 2), control2: .init(x: -48, y: 50))
      c.addCurve(
        to: .init(x: 148, y: 45), control1: .init(x: 48, y: 50), control2: .init(x: 80, y: 2))
      c.addCurve(
        to: .init(x: -148, y: 45), control1: .init(x: 80, y: 144), control2: .init(x: -80, y: 144))
      c.fillPath()
    }
    arc(-94, -74, -69, -86, -37, -69, 15)
    arc(37, -80, 62, -100, 94, -91, 15)
    for x: CGFloat in [-62, 62] {
      if x > 0 && style == "wink" {
        arc(24, -6, 62, -45, 100, -6, 15)
        continue
      }
      if !mono { oval(x, -13, 98, 111, 0xffffff) }
      oval(x + (x < 0 ? 7 : -7), -11, 47, 71, ink)
      if !mono { oval(x + (x < 0 ? -3 : -17), -29, 18, 18, 0xffffff) }
    }
    paint(ink)
    c.move(to: .init(x: -24, y: 32))
    c.addCurve(
      to: .init(x: 24, y: 32), control1: .init(x: -24, y: 12), control2: .init(x: 24, y: 12))
    c.addCurve(
      to: .init(x: -24, y: 32), control1: .init(x: 23, y: 60), control2: .init(x: -23, y: 60))
    c.fillPath()
    arc(-26, 69, 1, 93, 38, style == "wink" ? 52 : 60, 10)
  }
  NSGraphicsContext.restoreGraphicsState()
  let url = URL(fileURLWithPath: path)
  try! FileManager.default.createDirectory(
    at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
  if opaque { b.hasAlpha = false }
  try! b.representation(using: .png, properties: [:])!.write(to: url)
}
for style in ["light", "dark", "tint", "mono", "face"] {
  render(dir + style + ".png", 1024, style, 0.94)
}
for style in ["light", "dark", "tint"] {
  render(ios + "IziIcon.appiconset/" + style + ".png", 1024, style, 0.94)
}
for (density, size) in zip(["mdpi", "hdpi", "xhdpi", "xxhdpi", "xxxhdpi"], [48, 72, 96, 144, 192]) {
  render(res + "mipmap-" + density + "/ic_izi.png", size, "light", 0.88)
  for style in ["face", "mono"] {
    render(res + "drawable-" + density + "/izi_" + style + ".png", size * 9 / 4, style, 0.59)
  }
}
render(res + "drawable-xxxhdpi/izi_splash.png", 1152, "face", 0.57)
render(res + "drawable-xxxhdpi/izi_word.png", 704, "word")
for style in ["face", "word", "wink"] {
  render("assets/images/izi_" + style + ".png", 720, style)
  if style != "wink" {
    render(ios + "izi_" + style + ".imageset/izi_" + style + ".png", 720, style)
  }
}
