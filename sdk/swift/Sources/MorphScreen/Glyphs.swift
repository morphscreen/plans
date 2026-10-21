// The small marks the look is drawn with (render/theme.css's --i-* icons, on a
// 24-point grid, stroked 2 wide with round ends), from the same SVG path data,
// and the SVG path reader they share with the Phosphor icons.

import SwiftUI

enum Glyph: String {
    case check, cross, chevron, chevronRight, arrow, plus, minus, info, success, warning, danger, note
    case calendar, calendarPlus, clock, upload, camera, scan, mic, pin, user, share, link, folder, file, pen, quote, search, play, star, dash, copy

    /// The path, as theme.css draws it (circles and rounded rectangles written as arcs).
    var d: String {
        switch self {
        case .check: "M5 12.5l4.5 4.5L19 7.5"
        case .cross: "M6.5 6.5l11 11M17.5 6.5l-11 11"
        case .chevron: "M6 9l6 6 6-6"
        case .chevronRight: "M9 6l6 6-6 6"
        case .arrow: "M5 12h13M13 6.5l5.5 5.5-5.5 5.5"
        case .plus: "M12 5v14M5 12h14"
        case .minus: "M5 12h14"
        case .info: "M3 12a9 9 0 1 0 18 0a9 9 0 1 0-18 0M12 11v5.5M12 7.7v.2"
        case .success: "M3 12a9 9 0 1 0 18 0a9 9 0 1 0-18 0M8.2 12.3l2.6 2.6 5-5.3"
        case .warning: "M12 4L2.8 19.5h18.4zM12 10v4.2M12 16.9v.2"
        case .danger: "M3 12a9 9 0 1 0 18 0a9 9 0 1 0-18 0M12 7.5v5.5M12 16.2v.2"
        case .note: "M5 4.5h14v15H5zM8.5 9h7M8.5 12.5h7M8.5 16h4"
        case .calendar: "M6 5.5h12a2 2 0 0 1 2 2v10.5a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2V7.5a2 2 0 0 1 2-2zM4 10h16M8.5 3.5v4M15.5 3.5v4"
        case .calendarPlus: "M6 5.5h12a2 2 0 0 1 2 2v10.5a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2V7.5a2 2 0 0 1 2-2zM4 10h16M8.5 3.5v4M15.5 3.5v4M12 12.5v5M9.5 15h5"
        case .clock: "M3.5 12a8.5 8.5 0 1 0 17 0a8.5 8.5 0 1 0-17 0M12 7.5V12l3 2"
        case .upload: "M12 15.5V4.5M7.5 9L12 4.5 16.5 9M4.5 14.5V19a1 1 0 0 0 1 1h13a1 1 0 0 0 1-1v-4.5"
        case .camera: "M4 8.5h3.2L9 6h6l1.8 2.5H20V19H4zM8.7 13.2a3.3 3.3 0 1 0 6.6 0a3.3 3.3 0 1 0-6.6 0"
        case .scan: "M4 8.5V5h3.5M16.5 5H20v3.5M20 15.5V19h-3.5M7.5 19H4v-3.5M4 12h16"
        case .mic: "M12 3.5a3 3 0 0 1 3 3v5a3 3 0 0 1-6 0v-5a3 3 0 0 1 3-3zM5.5 11.5a6.5 6.5 0 0 0 13 0M12 18v2.5"
        case .pin: "M12 21s-6.5-6-6.5-11a6.5 6.5 0 0 1 13 0c0 5-6.5 11-6.5 11zM9.7 10a2.3 2.3 0 1 0 4.6 0a2.3 2.3 0 1 0-4.6 0"
        case .user: "M8.5 8.5a3.5 3.5 0 1 0 7 0a3.5 3.5 0 1 0-7 0M5 19.5c1.2-3.3 4-5 7-5s5.8 1.7 7 5"
        case .share: "M4 12a2.5 2.5 0 1 0 5 0a2.5 2.5 0 1 0-5 0M15 6a2.5 2.5 0 1 0 5 0a2.5 2.5 0 1 0-5 0M15 18a2.5 2.5 0 1 0 5 0a2.5 2.5 0 1 0-5 0M8.7 10.8l6.6-3.6M8.7 13.2l6.6 3.6"
        case .link: "M10 14a4.2 4.2 0 0 0 6 0l3-3a4.2 4.2 0 0 0-6-6l-1 1M14 10a4.2 4.2 0 0 0-6 0l-3 3a4.2 4.2 0 0 0 6 6l1-1"
        case .folder: "M3.5 7a1.5 1.5 0 0 1 1.5-1.5h4.3l2 2.2H19a1.5 1.5 0 0 1 1.5 1.5v8.3A1.5 1.5 0 0 1 19 19H5a1.5 1.5 0 0 1-1.5-1.5z"
        case .file: "M6.5 3.5h7.5l4.5 4.5v12.5h-12zM14 3.5V8h4.5"
        case .pen: "M4 20l1-4.2L15.6 5.2a2 2 0 0 1 2.8 0l.4.4a2 2 0 0 1 0 2.8L8.2 19zM13.5 7.3l3.2 3.2"
        case .quote: "M9.5 7H6.8A1.8 1.8 0 0 0 5 8.8v2.4A1.8 1.8 0 0 0 6.8 13H9v.5c0 1.8-1 3-3 3.5M19 7h-2.7a1.8 1.8 0 0 0-1.8 1.8v2.4a1.8 1.8 0 0 0 1.8 1.8h2.2v.5c0 1.8-1 3-3 3.5"
        case .search: "M4.5 11a6.5 6.5 0 1 0 13 0a6.5 6.5 0 1 0-13 0M16 16l4 4"
        case .play: "M8 5.5v13l10.5-6.5z"
        case .star: "M12 2.8l2.8 5.9 6.4.8-4.7 4.4 1.2 6.3L12 17.1l-5.7 3.1 1.2-6.3L2.8 9.5l6.4-.8z"
        case .dash: "M7 12h10"
        case .copy: "M9 9h10v10H9zM15 9V5H5v10h4"
        }
    }

    /// Drawn filled rather than stroked.
    var filled: Bool { self == .play || self == .star }
}

/// A glyph in the current foreground colour, `size` points square.
struct GlyphView: View {
    let glyph: Glyph
    var size: CGFloat = 16
    var weight: CGFloat = 2

    var body: some View {
        let shape = SVGShape(d: glyph.d, grid: 24)
        Group {
            if glyph.filled {
                shape.fill()
            } else {
                shape.stroke(style: StrokeStyle(lineWidth: weight * size / 24, lineCap: .round, lineJoin: .round))
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// An SVG path (M L H V C S Q T A Z, absolute and relative) drawn on a square
/// `grid` scaled to the frame: 24 for the theme's marks, 256 for Phosphor's icons.
struct SVGShape: Shape {
    let d: String
    var grid: CGFloat = 24

    func path(in rect: CGRect) -> Path {
        let k = min(rect.width, rect.height) / grid
        let ox = rect.minX + (rect.width - grid * k) / 2, oy = rect.minY + (rect.height - grid * k) / 2
        return Self.read(d) { q in CGPoint(x: ox + q.x * k, y: oy + q.y * k) }
    }

    /// The path in its own units, each point placed by `at`.
    static func read(_ d: String, at: (CGPoint) -> CGPoint = { $0 }) -> Path {
        var p = Path()
        var cur = CGPoint.zero, start = CGPoint.zero, lastCtl: CGPoint?
        var cmd: Character = "M"
        var nums: [CGFloat] = []
        func flush() {
            let rel = cmd.isLowercase
            let c = Character(cmd.lowercased())
            func pt(_ i: Int) -> CGPoint { rel ? CGPoint(x: cur.x + nums[i], y: cur.y + nums[i + 1]) : CGPoint(x: nums[i], y: nums[i + 1]) }
            var i = 0
            let n = ["m": 2, "l": 2, "h": 1, "v": 1, "c": 6, "s": 4, "q": 4, "t": 2, "a": 7, "z": 0][c] ?? 0
            if c == "z" {
                p.closeSubpath()
                cur = start
                lastCtl = nil
            }
            while n > 0 && i + n <= nums.count {
                switch c {
                case "m":
                    let q = pt(i)
                    if i == 0 { p.move(to: at(q)); start = q } else { p.addLine(to: at(q)) }
                    cur = q
                    lastCtl = nil
                case "l":
                    cur = pt(i)
                    p.addLine(to: at(cur))
                    lastCtl = nil
                case "h":
                    cur = CGPoint(x: rel ? cur.x + nums[i] : nums[i], y: cur.y)
                    p.addLine(to: at(cur))
                    lastCtl = nil
                case "v":
                    cur = CGPoint(x: cur.x, y: rel ? cur.y + nums[i] : nums[i])
                    p.addLine(to: at(cur))
                    lastCtl = nil
                case "c":
                    let c1 = pt(i), c2 = pt(i + 2), e = pt(i + 4)
                    p.addCurve(to: at(e), control1: at(c1), control2: at(c2))
                    lastCtl = c2
                    cur = e
                case "s":
                    let c1 = lastCtl.map { CGPoint(x: 2 * cur.x - $0.x, y: 2 * cur.y - $0.y) } ?? cur
                    let c2 = pt(i), e = pt(i + 2)
                    p.addCurve(to: at(e), control1: at(c1), control2: at(c2))
                    lastCtl = c2
                    cur = e
                case "q":
                    let c1 = pt(i), e = pt(i + 2)
                    p.addQuadCurve(to: at(e), control: at(c1))
                    lastCtl = c1
                    cur = e
                case "t":
                    let c1 = lastCtl.map { CGPoint(x: 2 * cur.x - $0.x, y: 2 * cur.y - $0.y) } ?? cur
                    let e = pt(i)
                    p.addQuadCurve(to: at(e), control: at(c1))
                    lastCtl = c1
                    cur = e
                case "a":
                    let e = rel ? CGPoint(x: cur.x + nums[i + 5], y: cur.y + nums[i + 6]) : CGPoint(x: nums[i + 5], y: nums[i + 6])
                    arc(&p, from: cur, to: e, rx: nums[i], ry: nums[i + 1], rotation: nums[i + 2], large: nums[i + 3] != 0, sweep: nums[i + 4] != 0, at: at)
                    cur = e
                    lastCtl = nil
                default: break
                }
                i += n
            }
            nums.removeAll(keepingCapacity: true)
        }
        var number = ""
        func endNumber() {
            if let v = Double(number) { nums.append(CGFloat(v)) }
            number = ""
        }
        for ch in d {
            let inFlag = cmd.lowercased() == "a" && [3, 4].contains(nums.count % 7)
            if ch.isLetter && ch != "e" {
                endNumber()
                flush()
                cmd = ch
            } else if inFlag && (ch == "0" || ch == "1") && number.isEmpty {
                // An arc's flags are one digit each and may be written without separators ("0 10 18").
                nums.append(ch == "1" ? 1 : 0)
            } else if ch == "-" {
                endNumber()
                number = "-"
            } else if ch == "." && number.contains(".") {
                endNumber()
                number = "."
            } else if ch == " " || ch == "," {
                endNumber()
            } else {
                number.append(ch)
            }
        }
        endNumber()
        flush()
        return p
    }

    /// An SVG arc as cubic curves (the endpoint form converted to centre form, per the SVG spec).
    private static func arc(_ p: inout Path, from a: CGPoint, to b: CGPoint, rx: CGFloat, ry: CGFloat, rotation: CGFloat, large: Bool, sweep: Bool, at: (CGPoint) -> CGPoint) {
        var rx = abs(rx), ry = abs(ry)
        guard rx > 0, ry > 0, a != b else { p.addLine(to: at(b)); return }
        let phi = rotation * .pi / 180, cosP = cos(phi), sinP = sin(phi)
        let dx = (a.x - b.x) / 2, dy = (a.y - b.y) / 2
        let x1 = cosP * dx + sinP * dy, y1 = -sinP * dx + cosP * dy
        let lambda = (x1 * x1) / (rx * rx) + (y1 * y1) / (ry * ry)
        if lambda > 1 { rx *= sqrt(lambda); ry *= sqrt(lambda) }
        let num = rx * rx * ry * ry - rx * rx * y1 * y1 - ry * ry * x1 * x1
        let den = rx * rx * y1 * y1 + ry * ry * x1 * x1
        var co = sqrt(max(0, num / den))
        if large == sweep { co = -co }
        let cx1 = co * rx * y1 / ry, cy1 = -co * ry * x1 / rx
        let cx = cosP * cx1 - sinP * cy1 + (a.x + b.x) / 2, cy = sinP * cx1 + cosP * cy1 + (a.y + b.y) / 2
        func angle(_ ux: CGFloat, _ uy: CGFloat, _ vx: CGFloat, _ vy: CGFloat) -> CGFloat {
            let s: CGFloat = ux * vy - uy * vx < 0 ? -1 : 1
            return s * acos(max(-1, min(1, (ux * vx + uy * vy) / (hypot(ux, uy) * hypot(vx, vy)))))
        }
        let t1 = angle(1, 0, (x1 - cx1) / rx, (y1 - cy1) / ry)
        var dt = angle((x1 - cx1) / rx, (y1 - cy1) / ry, (-x1 - cx1) / rx, (-y1 - cy1) / ry)
        if !sweep && dt > 0 { dt -= 2 * .pi } else if sweep && dt < 0 { dt += 2 * .pi }
        let segments = Int(ceil(abs(dt) / (.pi / 2)))
        let step = dt / CGFloat(segments)
        let kappa = 4 / 3 * tan(step / 4)
        func point(_ t: CGFloat) -> CGPoint { CGPoint(x: cx + rx * cos(t) * cosP - ry * sin(t) * sinP, y: cy + rx * cos(t) * sinP + ry * sin(t) * cosP) }
        func deriv(_ t: CGFloat) -> CGPoint { CGPoint(x: -rx * sin(t) * cosP - ry * cos(t) * sinP, y: -rx * sin(t) * sinP + ry * cos(t) * cosP) }
        var t = t1
        for _ in 0..<segments {
            let p0 = point(t), p3 = point(t + step), d0 = deriv(t), d3 = deriv(t + step)
            p.addCurve(to: at(p3), control1: at(CGPoint(x: p0.x + kappa * d0.x, y: p0.y + kappa * d0.y)), control2: at(CGPoint(x: p3.x - kappa * d3.x, y: p3.y - kappa * d3.y)))
            t += step
        }
    }
}
