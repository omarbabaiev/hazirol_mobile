// Run from repository root with swift tool/izi_icons.swift
import AppKit

let res = "android/app/src/main/res/"
let ios = "ios/Runner/Assets.xcassets/"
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
// Native launch screens share the adaptive icon foregrounds.
enum Expression: String, CaseIterable {
  case classic, wink, star, cool, sad, angry, spooky

  var background: (Int, Int) {
    switch self {
    case .classic: return (0x53deff, 0x1062d3)
    case .wink: return (0x6df6ba, 0x009782)
    case .star: return (0xff8065, 0xce244d)
    case .cool: return (0xb78aff, 0x4a22ba)
    case .sad: return (0x969fe9, 0x30458b)
    case .angry: return (0xff4b47, 0x93092f)
    case .spooky: return (0x55227c, 0x140d30)
    }
  }
}

func launcher(_ path: String, _ size: Int, _ face: Expression, _ style: String) throws {
  let mono = style == "mono"
  let adaptive = mono || style == "face"
  let tinted = style == "tint"
  let bitmap = NSBitmapImageRep(
    bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size,
    bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
    colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
  let c = NSGraphicsContext(bitmapImageRep: bitmap)!.cgContext
  let unit = CGFloat(size) / 300
  c.translateBy(x: CGFloat(size) / 2, y: CGFloat(size) / 2)
  c.scaleBy(x: unit, y: -unit)
  c.setLineCap(.round)
  c.setLineJoin(.round)
  func color(_ rgb: Int) -> CGColor {
    let r = CGFloat(rgb >> 16) / 255
    let g = CGFloat(rgb >> 8 & 255) / 255
    let b = CGFloat(rgb & 255) / 255
    let l = 0.30 * r + 0.59 * g + 0.11 * b
    return CGColor(red: tinted ? l : r, green: tinted ? l : g, blue: tinted ? l : b, alpha: 1)
  }
  func fill(_ rgb: Int) {
    c.setFillColor(color(rgb))
    c.fillPath()
  }
  func line(_ width: CGFloat, _ rgb: Int) {
    c.setStrokeColor(color(rgb))
    c.setLineWidth(width)
    c.strokePath()
  }
  func gradient(_ top: Int, _ bottom: Int, _ y1: CGFloat, _ y2: CGFloat) {
    c.saveGState()
    c.clip()
    let ramp = CGGradient(
      colorsSpace: CGColorSpaceCreateDeviceRGB(),
      colors: [color(top), color(bottom)] as CFArray, locations: nil)!
    c.drawLinearGradient(
      ramp, start: .init(x: 0, y: y1), end: .init(x: 0, y: y2),
      options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
    c.restoreGState()
  }
  func oval(_ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat) {
    c.addEllipse(in: CGRect(x: x - rx, y: y - ry, width: rx * 2, height: ry * 2))
  }
  func start(_ x: CGFloat, _ y: CGFloat) { c.move(to: .init(x: x, y: y)) }
  func curve(_ a: CGFloat, _ b: CGFloat, _ d: CGFloat, _ e: CGFloat, _ x: CGFloat, _ y: CGFloat) {
    c.addCurve(to: .init(x: x, y: y), control1: .init(x: a, y: b), control2: .init(x: d, y: e))
  }
  func mirrored(_ draw: () -> Void) {
    for sign: CGFloat in [-1, 1] {
      c.saveGState()
      c.scaleBy(x: sign, y: 1)
      draw()
      c.restoreGState()
    }
  }
  func spark(_ x: CGFloat, _ y: CGFloat, _ radius: CGFloat) {
    c.saveGState()
    c.translateBy(x: x, y: y)
    c.scaleBy(x: radius, y: radius)
    start(0, -1)
    for _ in 0..<4 {
      curve(0.18, -0.26, 0.24, -0.19, 0.88, 0)
      c.rotate(by: .pi / 2)
    }
    fill(0xfffac5)
    c.restoreGState()
  }

  if adaptive {
    // Keep the ear tips within a circular launcher mask.
    c.scaleBy(x: 0.505, y: 0.505)
  } else if style != "widget" {
    c.addRect(CGRect(x: -151, y: -151, width: 302, height: 302))
    let (top, bottom) = face.background
    gradient(style == "dark" ? bottom : top, style == "dark" ? 0x13122d : bottom, -150, 150)
  }
  let white = 0xffffff
  let brown = face == .spooky ? 0x271234 : 0x56221a
  if face == .wink { c.rotate(by: -0.105) }
  if face == .star { c.rotate(by: 0.055) }
  if face == .cool { c.translateBy(x: 0, y: 9) }

  // Ears and forehead share the same silhouette in monochrome.
  mirrored {
    start(24, -67)
    curve(47, -99, 98, -141, 116, -123)
    curve(135, -104, 123, -30, 105, 1)
    if mono {
      fill(white)
    } else {
      gradient(0xffb038, 0xf56013, -123, -45)
      start(76, -111)
      curve(94, -123, 109, -130, 116, -123)
      curve(124, -116, 126, -94, 124, -75)
      curve(112, -94, 96, -104, 76, -112)
      fill(0x9b3d22)
      start(55, -54)
      curve(65, -74, 94, -110, 104, -100)
      curve(114, -91, 110, -47, 94, -24)
      gradient(0xff9a93, 0xf94d57, -95, -32)
    }
  }
  start(0, -85)
  curve(70, -85, 102, -52, 119, 2)
  curve(121, 10, 131, 18, 143, 22)
  curve(139, 36, 134, 43, 125, 49)
  curve(136, 49, 140, 50, 144, 52)
  curve(126, 89, 54, 128, 0, 128)
  curve(-54, 128, -126, 89, -144, 52)
  curve(-140, 50, -136, 49, -125, 49)
  curve(-134, 43, -139, 36, -143, 22)
  curve(-131, 18, -121, 10, -119, 2)
  curve(-102, -52, -70, -85, 0, -85)
  if mono {
    fill(white)
    c.setBlendMode(.clear)
  } else {
    switch face {
    case .angry: gradient(0xff6325, 0xff9d23, -87, 62)
    case .spooky: gradient(0x742658, 0xff7819, -87, 62)
    default: gradient(0xffb331, 0xf45b0a, -87, 62)
    }
    start(-144, 52)
    curve(-105, 8, -68, 57, -26, 34)
    curve(-10, 24, 10, 24, 26, 34)
    curve(68, 57, 105, 8, 144, 52)
    curve(126, 89, 54, 128, 0, 128)
    curve(-54, 128, -126, 89, -144, 52)
    gradient(0xfff8e5, 0xffd4a5, 45, 128)
    mirrored {
      oval(103, 46, 15, 7)
      fill(0xffac79)
    }
  }

  if face == .angry || face == .spooky {
    mirrored {
      let spooky = face == .spooky
      start(13, 4)
      curve(38, -3, 78, -28, 96, spooky ? -39 : -32)
      curve(112, 18, 89, 47, 59, 47)
      curve(33, 47, 20, 26, 13, 4)
      fill(spooky ? 0x99fff3 : white)
      if mono { c.setBlendMode(.normal) }
      if spooky {
        start(54, -14)
        curve(70, -13, 66, 20, 54, 35)
        curve(42, 23, 40, 3, 54, -14)
        fill(mono ? white : brown)
      } else {
        oval(49, 12, 24, 27)
        fill(mono ? white : 0x36151b)
        if !mono {
          oval(58, 4, 7, 7)
          fill(white)
        }
      }
      if mono {
        c.setBlendMode(.clear)
      } else {
        start(14, 1)
        curve(48, -11, 79, -28, 101, spooky ? -45 : -35)
        line(15, brown)
      }
    }
    if face == .angry {
      mirrored {
        start(17, -36)
        curve(9, -37, 5, -42, 5, -51)
        line(7, 0xffedde)
        start(17, -23)
        curve(10, -22, 6, -19, 5, -13)
        line(7, 0xffedde)
      }
    }
  } else if face == .cool {
    start(-116, -12)
    curve(-65, -23, 65, -23, 116, -12)
    line(13, 0x231333)
    mirrored {
      start(12, -11)
      curve(15, -24, 93, -30, 106, -17)
      curve(113, -10, 108, 34, 91, 42)
      curve(74, 51, 39, 50, 26, 38)
      curve(15, 29, 9, 1, 12, -11)
      if mono { fill(white) } else { gradient(0x23132f, 0x46144b, -20, 46) }
      if !mono {
        start(23, -7)
        curve(32, -14, 90, -18, 96, -10)
        curve(99, -3, 94, 24, 84, 31)
        curve(74, 37, 46, 38, 36, 30)
        curve(26, 22, 21, 0, 23, -7)
        gradient(0x8142f4, 0x201546, -12, 30)
      }
    }
    if !mono {
      for x: CGFloat in [-60, 60] {
        start(x - 17, 17)
        c.addLine(to: .init(x: x - 2, y: -4))
        line(8, 0xf0b6ff)
        start(x, 13)
        c.addLine(to: .init(x: x + 12, y: -4))
        line(4, 0xb194ff)
      }
    }
    // Three-point gold crown with a ruby.
    c.setBlendMode(.normal)
    start(-38, -65)
    c.addLine(to: .init(x: -53, y: -117))
    c.addLine(to: .init(x: -22, y: -99))
    c.addLine(to: .init(x: 0, y: -135))
    c.addLine(to: .init(x: 22, y: -99))
    c.addLine(to: .init(x: 53, y: -117))
    c.addLine(to: .init(x: 38, y: -65))
    c.closePath()
    if mono {
      fill(white)
      c.setBlendMode(.clear)
    } else {
      gradient(0xffff9e, 0xffb005, -128, -68)
      for (x, y): (CGFloat, CGFloat) in [(-52, -116), (0, -132), (52, -116)] {
        oval(x, y, 7, 7)
        fill(0xffec70)
      }
    }
    start(-38, -66)
    curve(-21, -71, 21, -71, 38, -66)
    line(9, 0xffe050)
    oval(0, -91, 10, 12)
    fill(0xda235c)
  } else {
    for x: CGFloat in [-54, 54] {
      if face == .wink && x > 0 {
        start(23, 16)
        curve(39, -8, 66, -13, 86, 5)
        line(14, brown)
        start(28, 13)
        curve(44, 9, 59, 12, 72, 19)
        line(9, brown)
        continue
      }
      if !mono {
        oval(x, 3, 44, 47)
        fill(white)
      }
      let cx: CGFloat = x * 0.89
      oval(cx, face == .sad ? 1 : 7, 34, 38)
      if mono {
        fill(white)
        c.setBlendMode(.normal)
      } else {
        gradient(0x1d111b, 0x512123, -18, 44)
      }
      if face == .sad {
        oval(cx - 9, -13, 14, 14)
        oval(cx + 15, 8, 7, 7)
        fill(white)
      } else if face == .star {
        for i in 0..<10 {
          let angle = CGFloat(i) * .pi / 5 - .pi / 2
          let r: CGFloat = i.isMultiple(of: 2) ? 25 : 13
          let pt = CGPoint(x: cx + r * cos(angle), y: 8 + r * sin(angle))
          if i == 0 { c.move(to: pt) } else { c.addLine(to: pt) }
        }
        c.closePath()
        c.setFillColor(color(mono ? white : 0xffe344))
        c.setStrokeColor(color(mono ? white : 0xffe344))
        c.setLineWidth(4)
        c.drawPath(using: .fillStroke)
      } else {
        oval(cx - 11, -7, 11, 12)
        fill(white)
        if !mono {
          oval(cx + 15, 22, 5, 5)
          fill(0xffddbe)
        }
      }
      if mono { c.setBlendMode(.clear) }
    }
  }

  // Muzzle, tongue and a soft triangular nose.
  if face == .sad {
    mirrored {
      start(22, -64)
      curve(35, -51, 54, -47, 74, -48)
      line(11, brown)
    }
    start(-28, 85)
    curve(-17, 63, 17, 63, 28, 85)
    line(10, brown)
    start(-84, 39)
    curve(-77, 53, -65, 62, -67, 73)
    curve(-69, 94, -103, 92, -101, 68)
    curve(-100, 58, -91, 51, -84, 39)
    if mono { fill(white) } else {
      gradient(0x7eeaff, 0x0084fe, 45, 87)
      oval(-90, 66, 5, 7)
      fill(white)
    }
  } else if face == .angry {
    start(-34, 87)
    curve(-28, 76, -13, 69, 0, 73)
    curve(13, 69, 28, 76, 34, 87)
    line(11, brown)
  } else if face == .spooky {
    start(-65, 56)
    curve(-32, 75, 32, 75, 65, 56)
    curve(46, 125, -46, 125, -65, 56)
    fill(brown)
    if mono { c.setBlendMode(.normal) }
    mirrored {
      start(20, 68)
      c.addLine(to: .init(x: 30, y: 92))
      c.addLine(to: .init(x: 43, y: 63))
      fill(white)
    }
    if mono { c.setBlendMode(.clear) }
  } else {
    if face != .cool {
      let depth: CGFloat = face == .star ? 111 : 100
      start(-31, 65)
      curve(-19, 70, -10, 65, 0, 59)
      curve(10, 65, 19, 70, 31, 65)
      curve(23, depth + 10, -23, depth + 10, -31, 65)
      fill(0x641e20)
      if !mono {
        start(-18, depth - 9)
        curve(-10, depth - 20, 10, depth - 20, 18, depth - 9)
        curve(9, depth + 1, -9, depth + 1, -18, depth - 9)
        fill(0xff595d)
      }
    }
    start(-39, 57)
    curve(-34, 72, -10, 72, 0, 58)
    curve(10, 72, 34, 72, 39, 57)
    line(7, brown)
  }
  start(-17, 40)
  curve(-19, 30, 19, 30, 17, 40)
  curve(15, 57, -15, 57, -17, 40)
  fill(brown)
  if !mono {
    oval(-4, 38, 6, 2.5)
    fill(0xb65a3b)
    if face == .wink { spark(69, -34, 17) }
    if face == .classic || face == .wink {
      start(-19, -65)
      curve(-12, -75, -3, -78, 4, -75)
      curve(0, -73, -3, -68, -3, -64)
      curve(5, -71, 13, -72, 19, -69)
      curve(12, -66, 10, -60, 9, -55)
      curve(0, -64, -8, -61, -19, -65)
      fill(0xffce60)
    }
    if face == .star || face == .cool {
      spark(-119, 92, 15)
      spark(119, 82, 11)
    }
  }
  let url = URL(fileURLWithPath: path)
  try FileManager.default.createDirectory(
    at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
  if !adaptive && style != "widget" { bitmap.hasAlpha = false }
  try bitmap.representation(using: .png, properties: [:])!.write(to: url)
}

for face in Expression.allCases {
  let key = face.rawValue
  let suffix = face == .classic ? "" : "_" + key
  try launcher("build/izi-icons/izi_icon_\(key).png", 192, face, "light")
  if face == .sad || face == .angry || face == .spooky {
    try launcher("ios/StudyWidget/izi_\(key).png", 384, face, "widget")
  }
  let catalog = ios + (face == .classic ? "IziIcon" : "Izi" + key.capitalized) + ".appiconset/"
  for style in ["light", "dark", "tint"] {
    try launcher(catalog + style + ".png", 1024, face, style)
  }
  if face != .classic {
    let contents = try Data(
      contentsOf: URL(fileURLWithPath: ios + "IziIcon.appiconset/Contents.json"))
    try contents.write(to: URL(fileURLWithPath: catalog + "Contents.json"))
  }
  for (density, size) in zip(
    ["mdpi", "hdpi", "xhdpi", "xxhdpi", "xxxhdpi"], [48, 72, 96, 144, 192])
  {
    try launcher(res + "mipmap-\(density)/ic_izi\(suffix).png", size, face, "light")
    for style in ["face", "mono"] {
      try launcher(res + "drawable-\(density)/izi\(suffix)_\(style).png", size * 9 / 4, face, style)
    }
  }
  if face == .classic || face == .wink {
    let name = "izi_launch\(suffix)_face"
    try launcher(ios + "\(name).imageset/\(name).png", 432, face, "face")
  }
  let (top, bottom) = face.background
  let xml = String(
    format: """
      <shape xmlns:android="http://schemas.android.com/apk/res/android">
          <gradient android:angle="270" android:startColor="#%06X" android:endColor="#%06X"/>
      </shape>

      """, top, bottom)
  try xml.write(
    toFile: res + "drawable/izi_\(key)_background.xml", atomically: true, encoding: .utf8)
  let adaptive = """
    <adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
        <background android:drawable="@drawable/izi_\(key)_background"/>
        <foreground android:drawable="@drawable/izi\(suffix)_face"/>
        <monochrome android:drawable="@drawable/izi\(suffix)_mono"/>
    </adaptive-icon>

    """
  try adaptive.write(
    toFile: res + "mipmap-anydpi-v26/ic_izi\(suffix).xml", atomically: true, encoding: .utf8)
}
if CommandLine.arguments.contains("--launcher-only") { exit(0) }

for style in ["light", "dark", "tint", "mono", "face"] {
  render("assets/branding/orange/" + style + ".png", 1024, style, 0.94)
}
render(res + "drawable-xxxhdpi/izi_splash.png", 1152, "face", 0.57)
render(res + "drawable-xxxhdpi/izi_word.png", 704, "word")
for style in ["face", "word", "wink"] {
  render("assets/images/izi_" + style + ".png", 720, style)
  if style != "wink" {
    render(ios + "izi_" + style + ".imageset/izi_" + style + ".png", 720, style)
  }
}
