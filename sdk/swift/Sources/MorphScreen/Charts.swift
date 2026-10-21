// Charts, drawn from the core's own geometry: the chart's SVG in the node's
// HTML (the same drawing the web shows), painted here with the theme's
// colours. A new drawing (rows arriving, a series switched off) morphs from
// the last one point by point; the first one draws in. Hover or tap picks a
// category: a band on bars, a crosshair and dots on lines, the values as the
// answer wrote them in a tip. The legend switches series off and on.

import SwiftUI

/// A chart cell as a number: "$3.5k" is 3500, anything else is missing.
func chartNumber(_ v: String) -> Double? {
    let t = v.filter { !"$€£₹¥,% ".contains($0) && !$0.isWhitespace }
    var digits = ""
    var mult = 1.0
    for (i, c) in t.enumerated() {
        if c.isNumber || c == "." || ((c == "-" || c == "+") && i == 0) {
            digits.append(c)
        } else {
            switch c.lowercased() {
            case "k": mult = 1e3
            case "m": mult = 1e6
            case "b": mult = 1e9
            default: break
            }
            break
        }
    }
    return Double(digits).map { $0 * mult }
}

/// Which slice of a pie holds `angle`, measured in the values' own units (0
/// at the top, clockwise): the running totals are the slices' edges.
func pieSlice(at angle: Double, values: [Double]) -> Int? {
    var acc = 0.0
    for (k, v) in values.enumerated() {
        acc += max(v, 0)
        if angle < acc { return k }
    }
    return nil
}

/// Which spoke of a radar a point is nearest to (0 is straight up, then clockwise).
func radarSpoke(at p: CGPoint, in size: CGSize, count: Int) -> Int {
    let a = atan2(p.x - size.width / 2, -(p.y - size.height / 2))
    let turn = (a < 0 ? a + 2 * .pi : a) / (2 * .pi)
    return Int((turn * Double(count)).rounded()) % max(count, 1)
}

// MARK: - The core's drawing

struct ChartDrawing: Equatable {
    struct Element: Equatable {
        var tag: String
        var cls: String
        var key: String
        var nums: [String: CGFloat] = [:]
        var d: String = ""
        var points: [CGPoint] = []
        var lines: [String] = []
        var anchor = "start"

        /// The series it draws (s1 is 0), if any.
        var series: Int? {
            for c in cls.split(separator: " ") where c.count == 2 && c.first == "s" { return Int(c.dropFirst()).map { $0 - 1 } }
            return nil
        }
        func has(_ c: String) -> Bool { cls.split(separator: " ").contains { $0 == c } }
    }

    struct LegendItem: Equatable {
        let series: Int
        let name: String
        let value: String?
    }

    struct Variant: Equatable {
        var fit = "c-hi"
        var side = false
        var size = CGSize(width: 700, height: 276)
        var kind = "bar"
        var scale: [String: CGFloat] = [:]
        var elements: [Element] = []
        var legend: [LegendItem] = []
    }

    var title = ""
    var axis = ""
    var variants: [Variant] = []

    /// The drawing the core made for the space it has (its container queries:
    /// the mid one at 460 points or less, the low one at 340 or less).
    func variant(for width: CGFloat) -> Variant? {
        let want = width <= 340 ? ["c-lo", "c-mid", "c-hi"] : width <= 460 ? ["c-mid", "c-hi"] : ["c-hi"]
        for w in want { if let v = variants.first(where: { $0.fit.split(separator: " ").contains(Substring(w)) }) { return v } }
        return variants.first
    }

    init() {}

    init?(html: String) {
        guard let figStart = html.range(of: "<figure class=\"chart") else { return nil }
        let first = String(html[figStart.lowerBound...])
        if let cap = Self.inner(first, "figcaption") {
            let spans = Self.matches(#"<span class="axis">(.*?)</span>"#, cap)
            axis = spans.first.map { Self.plain($0[1]) } ?? ""
            title = Self.plain(cap.replacingOccurrences(of: #"<span class="axis">.*?</span>"#, with: "", options: .regularExpression))
        }
        // One drawing per width the core made (c-hi, c-mid, c-lo), or the only one.
        let parts = Self.matches(#"<div class="(c-[^"]+)">(.*?)</figure></div>"#, html)
        let blocks: [(String, String)] = parts.isEmpty ? [("c-hi", first)] : parts.map { ($0[1], $0[2]) }
        for (fit, block) in blocks {
            guard let svg = Self.matches(#"<svg ([^>]*)>(.*?)</svg>"#, block).first else { continue }
            var v = Variant()
            v.fit = fit
            v.side = block.contains("<figure class=\"chart side")
            let a = Self.attrs(svg[1])
            let box = (a["viewBox"] ?? "").split(separator: " ").compactMap { Double($0) }
            if box.count == 4 { v.size = CGSize(width: box[2], height: box[3]) }
            v.kind = a["data-kind"] ?? "bar"
            for (k, x) in a where k.hasPrefix("data-") && k != "data-kind" { if let n = Double(x) { v.scale[String(k.dropFirst(5))] = CGFloat(n) } }
            var seen: [String: Int] = [:]
            for m in Self.matches(#"<(line|rect|path|circle|polygon|text)\b([^>]*?)(?:/>|>(.*?)</\1>)"#, svg[2]) {
                let tag = m[1]
                let at = Self.attrs(m[2])
                var e = Element(tag: tag, cls: at["class"] ?? "", key: "")
                for k in ["x", "y", "x1", "x2", "y1", "y2", "width", "height", "rx", "cx", "cy", "r"] { if let s = at[k], let n = Double(s) { e.nums[k] = CGFloat(n) } }
                e.d = at["d"] ?? ""
                e.anchor = at["text-anchor"] ?? "start"
                e.points = (at["points"] ?? "").split(separator: " ").compactMap { p in
                    let xy = p.split(separator: ",").compactMap { Double($0) }
                    return xy.count == 2 ? CGPoint(x: xy[0], y: xy[1]) : nil
                }
                if tag == "text" {
                    let body = m.count > 3 ? m[3] : ""
                    let tspans = Self.matches(#"<tspan[^>]*>(.*?)</tspan>"#, body).map { Self.plain($0[1]) }
                    e.lines = tspans.isEmpty ? [Self.plain(body)] : tspans
                    if let dy = Self.matches(#"<tspan[^>]*dy="([^"]+)""#, body).first.flatMap({ Double($0[1]) }) { e.nums["dy"] = CGFloat(dy) }
                }
                // Marks keep their place from one drawing to the next (by series and row);
                // a tick by what it says; anything else by its order.
                let base = tag + "|" + e.cls + "|" + (at["data-i"] ?? "")
                let id = tag == "text" ? "text|" + e.lines.joined(separator: "\n") + "|" + e.anchor : base
                let n = seen[id, default: 0]
                seen[id] = n + 1
                e.key = id + "#\(n)"
                v.elements.append(e)
            }
            if let ul = Self.matches(#"<ul class="legend">(.*?)</ul>"#, block).first {
                v.legend = Self.matches(#"<li><i class="s(\d+)"></i>(.*?)</li>"#, ul[1]).compactMap { li in
                    guard let k = Int(li[1]) else { return nil }
                    let value = Self.matches(#"<span class="v">(.*?)</span>"#, li[2]).first.map { Self.plain($0[1]) }
                    let name = Self.plain(li[2].replacingOccurrences(of: #"<span class="v">.*?</span>"#, with: "", options: .regularExpression))
                    return LegendItem(series: k - 1, name: name, value: value)
                }
            }
            variants.append(v)
        }
        if variants.isEmpty { return nil }
    }

    static func matches(_ pattern: String, _ s: String) -> [[String]] {
        guard let re = try? NSRegularExpression(pattern: pattern, options: [.dotMatchesLineSeparators]) else { return [] }
        let ns = s as NSString
        return re.matches(in: s, range: NSRange(location: 0, length: ns.length)).map { m in
            (0..<m.numberOfRanges).map { m.range(at: $0).location == NSNotFound ? "" : ns.substring(with: m.range(at: $0)) }
        }
    }

    static func inner(_ s: String, _ tag: String) -> String? { matches("<\(tag)[^>]*>(.*?)</\(tag)>", s).first?[1] }

    static func attrs(_ s: String) -> [String: String] {
        var out: [String: String] = [:]
        for m in matches(#"([\w:-]+)="([^"]*)""#, s) { out[m[1]] = m[2] }
        return out
    }

    /// Markup as plain text: tags gone, entities read.
    static func plain(_ s: String) -> String {
        var t = s.replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
        for (e, c) in [("&lt;", "<"), ("&gt;", ">"), ("&quot;", "\""), ("&#39;", "'"), ("&nbsp;", "\u{a0}"), ("&amp;", "&")] { t = t.replacingOccurrences(of: e, with: c) }
        for m in matches("&#(x?)([0-9a-fA-F]+);", t) {
            if let n = UInt32(m[2], radix: m[1] == "x" ? 16 : 10), let u = UnicodeScalar(n) { t = t.replacingOccurrences(of: m[0], with: String(Character(u))) }
        }
        return t
    }
}

// MARK: - Morphing between drawings

/// The numbers of a path's d in order, and its commands, so two paths of the
/// same shape blend number by number.
private func pathParts(_ d: String) -> (cmds: String, nums: [CGFloat]) {
    var cmds = "", nums: [CGFloat] = [], cur = ""
    func end() { if let n = Double(cur) { nums.append(CGFloat(n)) }; cur = "" }
    for ch in d {
        if ch.isLetter && ch != "e" { end(); cmds.append(ch) } else if ch == "," || ch == " " { end() } else if ch == "-" && !cur.isEmpty && cur.last != "e" { end(); cur = "-" } else { cur.append(ch) }
    }
    end()
    return (cmds, nums)
}

private func blendPath(_ a: String, _ b: String, _ t: CGFloat) -> String? {
    let pa = pathParts(a), pb = pathParts(b)
    guard pa.cmds == pb.cmds, pa.nums.count == pb.nums.count else { return nil }
    var out = "", i = 0, cur = ""
    // Rebuild b's d with every number blended (arc flags stay b's: they're 0 or 1 in both).
    for ch in b {
        if ch.isLetter && ch != "e" || ch == "," || ch == " " {
            if !cur.isEmpty { out += fmt(pa.nums[i] + (pb.nums[i] - pa.nums[i]) * t); i += 1; cur = "" }
            out.append(ch)
        } else if ch == "-" && !cur.isEmpty && cur.last != "e" {
            out += fmt(pa.nums[i] + (pb.nums[i] - pa.nums[i]) * t); i += 1; cur = "-"
        } else { cur.append(ch) }
    }
    if !cur.isEmpty { out += fmt(pa.nums[i] + (pb.nums[i] - pa.nums[i]) * t) }
    return out
}

private func fmt(_ v: CGFloat) -> String { String(format: "%.2f", v) }

private func blend(_ a: ChartDrawing.Element, _ b: ChartDrawing.Element, _ t: CGFloat) -> ChartDrawing.Element {
    var e = b
    for (k, v) in b.nums { if let from = a.nums[k] { e.nums[k] = from + (v - from) * t } }
    if !a.d.isEmpty, let d = blendPath(a.d, b.d, t) { e.d = d }
    if a.points.count == b.points.count { e.points = zip(a.points, b.points).map { CGPoint(x: $0.x + ($1.x - $0.x) * t, y: $0.y + ($1.y - $0.y) * t) } }
    return e
}

/// Paints one drawing, or the way from the last one to this one at `t`
/// (the first drawing draws in: lines run out, bars grow, the rest fades in).
struct ChartCanvas: View, Animatable {
    let from: ChartDrawing.Variant?
    let to: ChartDrawing.Variant
    var t: CGFloat

    var animatableData: CGFloat {
        get { t }
        set { t = newValue }
    }

    var body: some View {
        Canvas { ctx, size in
            let k = size.width / to.size.width
            ctx.scaleBy(x: k, y: k)
            let old = Dictionary((from?.elements ?? []).map { ($0.key, $0) }, uniquingKeysWith: { a, _ in a })
            let new = Set(to.elements.map(\.key))
            // What leaves fades out under what arrives.
            if let from, t < 1 {
                for e in from.elements where !new.contains(e.key) { draw(e, in: &ctx, alpha: 1 - t, grow: 1) }
            }
            for e in to.elements {
                if let a = old[e.key] {
                    draw(t >= 1 ? e : blend(a, e, t), in: &ctx, alpha: 1, grow: 1)
                } else if from == nil {
                    // The first drawing: data draws in, the axes are there at once.
                    let data = e.series != nil || e.has("slice") || e.has("radar") || e.has("fill")
                    draw(e, in: &ctx, alpha: data && !(e.tag == "rect" || e.has("line")) ? t : 1, grow: data ? t : 1)
                } else {
                    draw(e, in: &ctx, alpha: t, grow: 1)
                }
            }
        }
    }

    private func color(_ e: ChartDrawing.Element) -> Color { e.series.map { Theme.series[$0 % Theme.series.count] } ?? Theme.ink3 }

    private func draw(_ e: ChartDrawing.Element, in ctx: inout GraphicsContext, alpha: CGFloat, grow: CGFloat) {
        guard alpha > 0.001 else { return }
        var c = ctx
        c.opacity = alpha
        let n = e.nums
        switch e.tag {
        case "line":
            var p = Path()
            p.move(to: CGPoint(x: n["x1"] ?? 0, y: n["y1"] ?? 0))
            p.addLine(to: CGPoint(x: n["x2"] ?? 0, y: n["y2"] ?? 0))
            c.stroke(p, with: .color(e.has("base") ? Theme.line2 : Theme.line), lineWidth: 1)
        case "rect":
            let x = n["x"] ?? 0, y = n["y"] ?? 0, w = n["width"] ?? 0, h = n["height"] ?? 0
            // Bars grow from their base: up, or right on a horizontal chart.
            let horizontal = to.kind == "horizontal"
            let r = horizontal ? CGRect(x: x, y: y, width: w * grow, height: h) : CGRect(x: x, y: y + h * (1 - grow), width: w, height: h * grow)
            c.fill(Path(roundedRect: r, cornerRadius: min(n["rx"] ?? 0, r.width / 2, r.height / 2)), with: .color(color(e)))
        case "path":
            let p = SVGShape.read(e.d)
            if e.has("slice") {
                c.fill(p, with: .color(color(e)))
                c.stroke(p, with: .color(Theme.surface), lineWidth: 2)
            } else if e.has("fill") {
                c.fill(p, with: .color(color(e).opacity(0.1)))
            } else {
                c.stroke(grow < 1 ? p.trimmedPath(from: 0, to: grow) : p, with: .color(color(e)), style: StrokeStyle(lineWidth: 2.25, lineCap: .round, lineJoin: .round))
            }
        case "circle":
            let r = (n["r"] ?? 0) * (grow < 1 ? grow : 1)
            let p = Path(ellipseIn: CGRect(x: (n["cx"] ?? 0) - r, y: (n["cy"] ?? 0) - r, width: 2 * r, height: 2 * r))
            c.fill(p, with: .color(color(e)))
            c.stroke(p, with: .color(Theme.surface), lineWidth: 1.5)
        case "polygon":
            var p = Path()
            p.addLines(e.points)
            p.closeSubpath()
            if e.has("ring") {
                c.stroke(p, with: .color(Theme.line), lineWidth: 1)
            } else {
                c.fill(p, with: .color(color(e).opacity(0.14)))
                c.stroke(p, with: .color(color(e)), style: StrokeStyle(lineWidth: 1.75, lineJoin: .round))
            }
        case "text":
            let ux: CGFloat = e.anchor == "middle" ? 0.5 : e.anchor == "end" ? 1 : 0
            for (i, line) in e.lines.enumerated() {
                let text = Text(line).font(Theme.font(\.caption, size: 12)).monospacedDigit().foregroundColor(Theme.ink3)
                // SVG places text by its baseline; Plex's ascent is 79% of its line.
                c.draw(text, at: CGPoint(x: n["x"] ?? 0, y: (n["y"] ?? 0) + CGFloat(i) * (n["dy"] ?? 14)), anchor: UnitPoint(x: ux, y: 0.79))
            }
        default: break
        }
    }
}

// MARK: - The chart

struct AnswerKey: EnvironmentKey {
    static let defaultValue: Answer? = nil
}

extension EnvironmentValues {
    /// The answer being drawn (charts ask the core for their drawing).
    var morphAnswer: Answer? {
        get { self[AnswerKey.self] }
        set { self[AnswerKey.self] = newValue }
    }
}

struct ChartView: View {
    let node: UINode
    @Environment(\.morphAnswer) private var answer
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hidden: [Int] = []
    @State private var width: CGFloat = 700
    @State private var shown: ChartDrawing.Variant?
    @State private var last: ChartDrawing.Variant?
    @State private var t: CGFloat = 1
    @State private var pick: CGPoint?

    private var drawing: ChartDrawing? {
        // The node's data is read so the drawing follows each row that arrives.
        _ = node.data
        _ = node.closed
        return answer.flatMap { ChartDrawing(html: $0.nodeHTML(node.id, hidden: hidden)) }
    }

    var body: some View {
        let d = drawing
        let v = d?.variant(for: width)
        VStack(alignment: .leading, spacing: Tokens.s3) {
            if let d, !d.title.isEmpty || !d.axis.isEmpty {
                HStack(alignment: .firstTextBaseline, spacing: Tokens.s3) {
                    Text(keepIDs(d.title)).type(\.headline).fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                    if !d.axis.isEmpty { Text(d.axis).type(\.footnote, weight: 450).foregroundColor(Theme.ink3) }
                }
            }
            if let v {
                if v.side {
                    // A pie with room: the legend beside it, one slice a row with its share.
                    HStack(alignment: .center, spacing: Tokens.s6) {
                        plot(v).frame(width: 200)
                        SideLegend(items: v.legend, hidden: $hidden)
                    }
                } else {
                    plot(v)
                    if !v.legend.isEmpty { ChartLegend(items: v.legend, hidden: $hidden) }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
        .onChange(of: v) { old, new in
            guard let new else { return }
            last = shown ?? old
            shown = new
            t = 0
            morphing(reduceMotion, .spring(duration: 0.45, bounce: 0)) { t = 1 }
        }
        .onAppear {
            shown = v
            t = reduceMotion ? 1 : 0
            last = nil
            morphing(reduceMotion, .timingCurve(0.2, 0, 0, 1, duration: Tokens.slow * 2.5)) { t = 1 }
        }
        .accessibilityElement(children: .contain)
    }

    private func plot(_ v: ChartDrawing.Variant) -> some View {
        let current = shown ?? v
        return ChartCanvas(from: last, to: current, t: t)
            .aspectRatio(v.size.width / max(v.size.height, 1), contentMode: .fit)
            .overlay { GeometryReader { g in ChartPicker(variant: current, node: node, hidden: hidden, size: g.size, pick: $pick) } }
            .accessibilityElement()
            .accessibilityLabel(node.attr("title") ?? "Chart")
            .accessibilityValue(summary)
    }

    /// The data in words, for screen readers (the web has a hidden table).
    private var summary: String {
        guard case let .table(columns, rows) = node.data else { return "" }
        return rows.map { r in
            (r.first ?? "") + ": " + columns.dropFirst().enumerated().compactMap { k, c in k + 1 < r.count ? (columns.count > 2 ? "\(c) " : "") + r[k + 1] : nil }.joined(separator: ", ")
        }.joined(separator: "; ")
    }
}

/// Hover or tap: which category (or slice, or spoke) is under the pointer,
/// marked on the chart, its values in a tip.
private struct ChartPicker: View {
    let variant: ChartDrawing.Variant
    let node: UINode
    let hidden: [Int]
    let size: CGSize
    @Binding var pick: CGPoint?

    private var k: CGFloat { size.width / variant.size.width }

    var body: some View {
        let table: ([String], [[String]]) = if case let .table(c, r) = node.data { (c, r) } else { ([], []) }
        let index = pick.flatMap { at($0, rows: table.1) }
        ZStack(alignment: .topLeading) {
            Color.clear.contentShape(Rectangle())
            if let index, let p = pick {
                marks(index, rows: table.1)
                ChartTip(head: head(index, table), rows: tipRows(index, table))
                    .fixedSize()
                    .alignmentGuide(.leading) { d in -min(max(p.x + 14, 0), size.width - d.width) }
                    .alignmentGuide(.top) { d in -max(min(p.y - d.height - 10, size.height - d.height), 0) }
                    .allowsHitTesting(false)
            }
        }
        .onContinuousHover { phase in
            switch phase {
            case let .active(p): pick = p
            case .ended: pick = nil
            }
        }
        .gesture(DragGesture(minimumDistance: 0).onChanged { pick = $0.location }.onEnded { _ in })
    }

    /// The category (or slice) under a point, in the drawing's own units.
    private func at(_ p: CGPoint, rows: [[String]]) -> Int? {
        let q = CGPoint(x: p.x / k, y: p.y / k)
        let s = variant.scale
        switch variant.kind {
        case "pie", "donut":
            let c = CGPoint(x: variant.size.width / 2, y: variant.size.height / 2)
            let a = atan2(q.x - c.x, -(q.y - c.y))
            let turn = (a < 0 ? a + 2 * .pi : a) / (2 * .pi)
            // Slices switched off in the legend take no room.
            let values = rows.enumerated().map { k, r in hidden.contains(k) ? 0 : max(chartNumber(r.count > 1 ? r[1] : "") ?? 0, 0) }
            return pieSlice(at: turn * values.reduce(0, +), values: values)
        case "radar":
            return radarSpoke(at: q, in: variant.size, count: max(rows.count, 1))
        default:
            guard let l = s["l"], let t = s["t"], let pw = s["pw"], let ph = s["ph"], let n = s["n"], n > 0 else { return nil }
            if variant.kind == "horizontal" {
                guard q.y >= t, q.y <= t + ph else { return nil }
                return min(Int((q.y - t) / (ph / n)), Int(n) - 1)
            }
            guard q.x >= l, q.x <= l + pw else { return nil }
            return min(Int((q.x - l) / (pw / n)), Int(n) - 1)
        }
    }

    /// A band over a bar's category, a crosshair and a dot on each line.
    @ViewBuilder private func marks(_ i: Int, rows: [[String]]) -> some View {
        let s = variant.scale
        if let l = s["l"], let t = s["t"], let pw = s["pw"], let ph = s["ph"], let n = s["n"], n > 0 {
            let bw = pw / n
            if variant.kind == "horizontal" {
                Rectangle().fill(Theme.ink.opacity(0.05)).frame(width: pw * k, height: ph / n * k).offset(x: l * k, y: (t + CGFloat(i) * ph / n) * k)
            } else if ["line", "area"].contains(variant.kind) {
                let x = (l + bw * (CGFloat(i) + 0.5)) * k
                Path { p in p.move(to: CGPoint(x: x, y: t * k)); p.addLine(to: CGPoint(x: x, y: (t + ph) * k)) }
                    .stroke(Theme.ink3, style: StrokeStyle(lineWidth: 1, dash: [2, 3]))
                let lo = s["lo"] ?? 0, hi = s["hi"] ?? 1
                ForEach(Array((rows.indices.contains(i) ? rows[i] : []).dropFirst().enumerated()), id: \.offset) { j, raw in
                    if !hidden.contains(j), let v = chartNumber(raw) {
                        Circle().fill(Theme.series[j % Theme.series.count]).overlay(Circle().stroke(Theme.surface, lineWidth: 2))
                            .frame(width: 9, height: 9)
                            .position(x: x, y: (t + ph - (CGFloat(v) - lo) / max(hi - lo, 1e-9) * ph) * k)
                    }
                }
            } else if variant.kind != "scatter" {
                Rectangle().fill(Theme.ink.opacity(0.05)).frame(width: bw * k, height: ph * k).offset(x: (l + CGFloat(i) * bw) * k, y: t * k)
            }
        }
    }

    private func head(_ i: Int, _ table: ([String], [[String]])) -> String { table.1.indices.contains(i) ? table.1[i].first ?? "" : "" }

    private func tipRows(_ i: Int, _ table: ([String], [[String]])) -> [(Int, String, String)] {
        guard table.1.indices.contains(i) else { return [] }
        let row = table.1[i]
        if ["pie", "donut"].contains(variant.kind) {
            let total = table.1.map { max(chartNumber($0.count > 1 ? $0[1] : "") ?? 0, 0) }.reduce(0, +)
            let v = chartNumber(row.count > 1 ? row[1] : "") ?? 0
            return [(i, row.count > 1 ? row[1] : "", total > 0 ? "\(Int((v / total * 100).rounded()))%" : "")]
        }
        return table.0.dropFirst().enumerated().compactMap { j, name in
            hidden.contains(j) || j + 1 >= row.count ? nil : (j, name, row[j + 1])
        }
    }
}

/// The values at the picked place: the category, then each series' value as written.
struct ChartTip: View {
    let head: String
    let rows: [(Int, String, String)]

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(keepIDs(head)).type(\.caption, weight: 550).foregroundColor(Theme.ink3)
            ForEach(Array(rows.enumerated()), id: \.offset) { _, r in
                HStack(spacing: Tokens.s2) {
                    RoundedRectangle(cornerRadius: 2).fill(Theme.series[r.0 % Theme.series.count]).frame(width: 8, height: 8)
                    Text(keepIDs(r.1)).foregroundColor(Theme.ink2)
                    Spacer(minLength: Tokens.s3)
                    Text(keepIDs(r.2)).fontWeight(.semibold).foregroundColor(Theme.ink).monospacedDigit()
                }
                .typeScope(\.footnote)
            }
        }
        .padding(.horizontal, 10).padding(.vertical, Tokens.s2)
        .frame(minWidth: 140, maxWidth: 260, alignment: .leading)
        .background { Surface(lifted: true, radius: Theme.radiusControl) }
    }
}

/// The series under a chart: a swatch and a name each, pressed to switch it off.
struct ChartLegend: View {
    let items: [ChartDrawing.LegendItem]
    @Binding var hidden: [Int]

    var body: some View {
        FlowLayout(spacing: Tokens.s4) {
            ForEach(items, id: \.series) { it in
                let off = hidden.contains(it.series)
                Button { toggle(it.series) } label: {
                    HStack(spacing: 6) {
                        RoundedRectangle(cornerRadius: 2).fill(Theme.series[it.series % Theme.series.count]).frame(width: 9, height: 9).opacity(off ? 0.3 : 1)
                        Text(keepIDs(it.name)).strikethrough(off, color: Theme.line2).foregroundColor(off ? Theme.ink3 : Theme.ink2)
                        if let v = it.value { Text(v).foregroundColor(Theme.ink3).monospacedDigit() }
                    }
                    .type(\.footnote)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityValue(off ? "Hidden" : "Shown")
            }
        }
    }

    private func toggle(_ s: Int) {
        if hidden.contains(s) { hidden.removeAll { $0 == s } } else if hidden.count + 1 < items.count { hidden.append(s) }
    }
}

/// A pie's legend beside it: a row a slice, its share in ink, hairlines between.
private struct SideLegend: View {
    let items: [ChartDrawing.LegendItem]
    @Binding var hidden: [Int]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(items.enumerated()), id: \.offset) { k, it in
                let off = hidden.contains(it.series)
                Button {
                    if off { hidden.removeAll { $0 == it.series } } else if hidden.count + 1 < items.count { hidden.append(it.series) }
                } label: {
                    HStack(spacing: 6) {
                        RoundedRectangle(cornerRadius: 2).fill(Theme.series[it.series % Theme.series.count]).frame(width: 9, height: 9).opacity(off ? 0.3 : 1)
                        Text(keepIDs(it.name)).strikethrough(off, color: Theme.line2).foregroundColor(off ? Theme.ink3 : Theme.ink2)
                        if let v = it.value { Text(v).fontWeight(.medium).foregroundColor(Theme.ink).monospacedDigit() }
                        Spacer(minLength: 0)
                    }
                    .type(\.callout)
                    .padding(.vertical, 7)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .overlay(alignment: .bottom) { if k < items.count - 1 { Rectangle().fill(Theme.line).frame(height: 1) } }
            }
        }
        .frame(maxWidth: .infinity)
    }
}
