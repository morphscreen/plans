// Layout and display components: Card, Columns, Tabs, Details, Steps,
// Callout, Stat, Badge, Progress, Avatar, Gallery, FollowUps, Button. Each
// follows the web's look (render/theme.css): one outer card with a hairline
// and a resting shadow, quiet tiles inside it, tone as a tint with a mark.

import SwiftUI

struct CardView: View {
    let node: UINode
    @Environment(\.morphInTile) private var inTile
    @Environment(\.morphCompact) private var compact

    /// What the card is drawn as: a card on the answer, a card in a cell of
    /// the answer's columns, a section inside a card, or a tile in a card's columns.
    private enum Kind { case card, cellCard, section, tile }

    private var kind: Kind {
        let nested = node.cardDepth > 0
        return nested ? (inTile ? .tile : .section) : (inTile ? .cellCard : .card)
    }

    var body: some View {
        let kind = kind
        let small = kind != .card
        VStack(alignment: .leading, spacing: 0) {
            if node.attr("title") != nil || node.attr("subtitle") != nil {
                VStack(alignment: .leading, spacing: 2) {
                    if let t = node.attr("title") {
                        HStack(alignment: .firstTextBaseline, spacing: 0) {
                            if let icon = node.icon {
                                IconView(path: icon, size: small ? 17 : 19.5).foregroundColor(Theme.ink3).padding(.trailing, small ? 7 : 8)
                                    .alignmentGuide(.firstTextBaseline) { $0[.bottom] - 3.5 }
                            }
                            Text(keepIDs(t)).type(small ? \.headline : \.title3).fixedSize(horizontal: false, vertical: true)
                        }
                        .accessibilityAddTraits(.isHeader)
                    }
                    if let s = node.attr("subtitle") { Text(keepIDs(s)).type(\.footnote).foregroundColor(Theme.ink2).fixedSize(horizontal: false, vertical: true) }
                }
                .padding(.bottom, kind == .card ? Tokens.s5 : Tokens.s3)
            }
            if kind == .card, let photo = leadPhoto(node) {
                // A photo first and only text after it: beside the text when there's room.
                let rest = Array(node.children.dropFirst())
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .top, spacing: Tokens.s5) {
                        Photo(src: photo.src, alt: photo.alt, credit: photo.credit, width: 500).frame(width: 290)
                        Children(nodes: rest).frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .frame(minWidth: 580, idealWidth: 580, maxWidth: .infinity)
                    Children(nodes: node.children)
                }
            } else {
                Children(nodes: node.children)
            }
        }
        .environment(\.morphInTile, false)
        .environment(\.morphLevel, .inside)
        // In a Columns row the card fills the row's height, so cards side by side match.
        .frame(maxWidth: .infinity, maxHeight: inTile ? .infinity : nil, alignment: .topLeading)
        .padding(.horizontal, kind == .card ? (compact ? Tokens.s4 : 20) : kind == .tile ? Tokens.s4 + 2 : kind == .cellCard ? Tokens.s4 : 0)
        .padding(.vertical, kind == .card ? (compact ? Tokens.s4 : 20) : kind == .section ? 0 : Tokens.s4)
        .background {
            switch kind {
            case .card, .cellCard: Surface()
            case .tile: RoundedRectangle(cornerRadius: Theme.radius).fill(Theme.tile)
            case .section: EmptyView()
            }
        }
    }
}

/// The outer card: the surface, a hairline and a resting shadow (or a lifted one).
struct Surface: View {
    var lifted = false
    var radius: CGFloat? = nil
    var body: some View {
        let shape = RoundedRectangle(cornerRadius: radius ?? Theme.radius)
        shape.fill(Theme.surface)
            .overlay(shape.strokeBorder(Theme.line))
            .depth(lifted: lifted, in: shape)
    }
}

/// A card's leading photo, when the card opens with a paragraph that is only
/// a photo and holds nothing but text after it.
func leadPhoto(_ node: UINode) -> GalleryImage? {
    guard let first = node.children.first, first.type == "p", node.children.count > 1 else { return nil }
    let images = inlineImages(first.spans)
    let words = plainText(first.spans.filter { if case .image = $0 { false } else { true } }).trimmingCharacters(in: .whitespacesAndNewlines)
    guard images.count == 1, words.isEmpty, images[0].src != "find" else { return nil }
    let text: Set<String> = ["p", "ul", "ol", "quote", "h"]
    return node.children.dropFirst().allSatisfy { text.contains($0.type) } ? images[0] : nil
}

struct ColumnsView: View {
    let node: UINode
    var body: some View {
        let items = node.children
        if !items.isEmpty && items.allSatisfy({ $0.type == "Button" }) {
            FlowLayout(spacing: Tokens.s2) { ForEach(items) { NodeView(node: $0) } }
        } else {
            // The core's plan once the Columns close; until then a guess from what has arrived.
            let plan: (per: Int, min: Int) = if case let .layout(per, min) = node.data { (per, min) } else { (columnsPlan(items).perRow, columnsPlan(items).rich ? 200 : 140) }
            ColumnsLayout(perRow: plan.per, minWidth: CGFloat(plan.min), spacing: Tokens.s3) {
                ForEach(items) { item in
                    NodeView(node: item)
                        // Buttons sit at the foot of their cell; everything else fills it.
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: buttonTypes.contains(item.type) ? .bottomLeading : .topLeading)
                }
            }
            .environment(\.morphInTile, true)
        }
    }
}

struct TabsView: View {
    let node: UINode
    @State private var selected = 0
    @Namespace private var line
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let tabs = node.children.filter { $0.type == "Tab" }
        VStack(alignment: .leading, spacing: Tokens.s4) {
            // The names in one row that scrolls sideways on a phone; the underline slides.
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: Tokens.s5) {
                    ForEach(Array(tabs.enumerated()), id: \.element.id) { k, t in
                        Button {
                            withAnimation(reduceMotion ? nil : .spring(duration: Tokens.slow, bounce: 0.15)) { selected = k }
                        } label: {
                            Text(t.attr("title") ?? "Tab \(k + 1)").type(\.callout, weight: 600)
                                .foregroundColor(k == selected ? Theme.ink : Theme.ink3)
                                .padding(.vertical, Tokens.s2)
                                .overlay(alignment: .bottom) {
                                    if k == selected { RoundedRectangle(cornerRadius: 1).fill(Theme.ink).frame(height: 2).matchedGeometryEffect(id: "line", in: line) }
                                }
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(k == selected ? [.isSelected] : [])
                    }
                }
            }
            .background(alignment: .bottom) { Rectangle().fill(Theme.line).frame(height: 1) }
            if selected < tabs.count { Children(nodes: tabs[selected].children).environment(\.morphLevel, .inside) }
        }
    }
}

struct DetailsView: View {
    let node: UINode
    @State private var open: Bool?
    @Environment(\.morphFollowsDetails) private var follows
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let isOpen = open ?? node.flag("open")
        VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(reduceMotion ? nil : .snappy(duration: Tokens.base)) { open = !isOpen }
            } label: {
                HStack(alignment: .firstTextBaseline, spacing: Tokens.s3) {
                    Text(keepIDs(node.attr("title") ?? "")).type(\.body, weight: 600).foregroundColor(Theme.ink).fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                    // A plus that becomes a minus (the shared marks, morphed point by point).
                    MarkShape(from: Marks.plus, to: Marks.minus, t: isOpen ? 1 : 0)
                        .stroke(Theme.ink3, style: StrokeStyle(lineWidth: 2 * 16 / 24, lineCap: .round, lineJoin: .round))
                        .frame(width: 16, height: 16)
                        .alignmentGuide(.firstTextBaseline) { $0[.bottom] - 3 }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityValue(isOpen ? "Expanded" : "Collapsed")
            if isOpen {
                Children(nodes: node.children).environment(\.morphLevel, .inside).foregroundColor(Theme.ink2).padding(.top, Tokens.s4)
            }
        }
        .padding(.vertical, Tokens.s3)
        .overlay(alignment: .top) { if !follows { Rectangle().fill(Theme.line).frame(height: 1) } }
        .overlay(alignment: .bottom) { Rectangle().fill(Theme.line).frame(height: 1) }
        .clipped()
    }
}

struct StepsView: View {
    let node: UINode
    var body: some View {
        let steps = node.children.filter { $0.type == "Step" }
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(steps.enumerated()), id: \.element.id) { k, step in
                let status = step.attr("status") ?? "todo"
                let last = k == steps.count - 1
                HStack(alignment: .top, spacing: 14) {
                    StepMark(number: k + 1, status: status)
                    VStack(alignment: .leading, spacing: 0) {
                        Text(keepIDs(step.attr("title") ?? "")).type(\.body, weight: status == "todo" ? 500 : 600)
                            .foregroundColor(status == "todo" ? Theme.ink2 : Theme.ink)
                            .fixedSize(horizontal: false, vertical: true)
                        if let sub = step.attr("subtitle"), !sub.trimmingCharacters(in: .whitespaces).isEmpty {
                            Text(keepIDs(sub)).type(\.footnote).foregroundColor(Theme.ink3).fixedSize(horizontal: false, vertical: true)
                        }
                        if !step.children.isEmpty {
                            Children(nodes: step.children, spacing: 6).typeScope(\.callout).foregroundColor(Theme.ink2).padding(.top, 2)
                        }
                    }
                    .padding(.bottom, last ? 0 : Tokens.s4)
                }
                // The rail down to the next step, in the accent once this one is done.
                .background(alignment: .topLeading) {
                    if !last {
                        Rectangle().fill(status == "done" ? Theme.accent : Theme.line2).frame(width: 1.5)
                            .padding(.top, 28).padding(.bottom, 3).padding(.leading, 10.25)
                    }
                }
            }
        }
    }
}

/// A step's circle: its number, the accent ring when current, filled with a check when done.
struct StepMark: View {
    let number: Int
    let status: String
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let done = status == "done"
        ZStack {
            Circle().fill(done ? Theme.accent : Theme.surface)
            Circle().strokeBorder(done || status == "current" ? Theme.accent : Theme.line2, lineWidth: 1.5)
            if done {
                GlyphView(glyph: .check, size: 13, weight: 2.6).foregroundColor(Theme.accentInk)
                    .transition(reduceMotion ? .identity : .scale(scale: 0.4).combined(with: .opacity))
            } else {
                Text("\(number)").font(Theme.font(\.mono, weight: 600, size: 11)).foregroundColor(status == "current" ? Theme.accent : Theme.ink3)
            }
        }
        .frame(width: 22, height: 22)
        .background { if status == "current" { Circle().fill(Theme.accentBg).padding(-3) } }
        .padding(.top, 1)
    }
}

struct CalloutView: View {
    let node: UINode
    var body: some View {
        let tone = node.attr("tone") ?? "info"
        let (fg, bg) = tone == "neutral" ? (Theme.ink3, Theme.tile) : Theme.tone(tone)
        let mark: Glyph = switch tone {
        case "success": .success
        case "warning": .warning
        case "danger": .danger
        case "neutral": .note
        default: .info
        }
        HStack(alignment: .top, spacing: 10) {
            GlyphView(glyph: mark, size: 18).foregroundColor(fg).padding(.top, 1.5)
            VStack(alignment: .leading, spacing: Tokens.s1) {
                if let t = node.attr("title") { Text(keepIDs(t)).type(\.callout, weight: 620).foregroundColor(Theme.ink).fixedSize(horizontal: false, vertical: true) }
                Children(nodes: node.children, spacing: Tokens.s1).foregroundColor(Theme.ink2)
            }
            .typeScope(\.callout)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 14).padding(.vertical, Tokens.s3)
        .background(bg, in: RoundedRectangle(cornerRadius: Theme.radius))
    }
}

struct StatView: View {
    let node: UINode
    @Environment(\.morphInTile) private var inTile
    @Environment(\.morphLevel) private var level

    var body: some View {
        let change = (node.attr("change") ?? "").trimmingCharacters(in: .whitespaces)
        let tone = node.attr("tone").flatMap { ["info", "success", "warning", "danger"].contains($0) ? $0 : nil }
        // Its tone (the colour) and its direction (the arrow) are separate: a rise can be bad news.
        let down = change.hasPrefix("-") || change.hasPrefix("\u{2212}") || change.hasPrefix("\u{2013}")
        let up = !down && (change.hasPrefix("+") || change.hasPrefix("\u{2191}") || change.hasPrefix("\u{25B2}") || (!change.isEmpty && tone == nil))
        let (pillFg, pillBg): (Color, Color) = tone.map { Theme.tone($0) } ?? (down ? (Theme.bad, Theme.badBg) : up ? (Theme.good, Theme.goodBg) : (Theme.ink2, Theme.tile))
        // The change's number (with its unit) is the pill; what it's compared with follows as text.
        let (num, rest) = statChangeParts(change)
        VStack(alignment: .leading, spacing: 3) {
            HStack(alignment: .firstTextBaseline, spacing: 0) {
                if let tone, change.isEmpty { Circle().fill(Theme.tone(tone).0).frame(width: 6, height: 6).padding(.trailing, 6).alignmentGuide(.firstTextBaseline) { $0[.bottom] - 1 } }
                if let icon = node.icon { IconView(path: icon, size: 15).foregroundColor(Theme.ink3).padding(.trailing, 6).alignmentGuide(.firstTextBaseline) { $0[.bottom] - 3 } }
                Text(keepIDs(node.attr("label") ?? "")).type(\.footnote, weight: 550).foregroundColor(Theme.ink2).fixedSize(horizontal: false, vertical: true)
            }
            Text(node.attr("value") ?? "").font(Theme.font(\.display)).tracking(Theme.current.type.display.tracking).monospacedDigit()
                .minimumScaleFactor(0.5).lineLimit(2).padding(.vertical, 0.5)
            if !change.isEmpty {
                HStack(alignment: .firstTextBaseline, spacing: 5) {
                    if !num.isEmpty {
                        HStack(spacing: 4) {
                            if up || down { Triangle(down: down).fill(pillFg).frame(width: 7, height: 6) }
                            Text(keepIDs(num)).typeScope(\.caption, weight: 600).monospacedDigit()
                        }
                        .foregroundColor(pillFg)
                        .padding(.leading, 6).padding(.trailing, 7).frame(height: 20)
                        .background(pillBg, in: RoundedRectangle(cornerRadius: Theme.radiusSmall))
                    }
                    if !rest.isEmpty { Text(keepIDs(rest)).typeScope(\.caption).foregroundColor(Theme.ink3).fixedSize(horizontal: false, vertical: true) }
                }
            }
            if let note = node.attr("note") { Text(keepIDs(note)).type(\.caption).foregroundColor(Theme.ink3).fixedSize(horizontal: false, vertical: true) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, inTile && level == .inside ? 0 : 14).padding(.horizontal, inTile && level == .inside ? 0 : Tokens.s4)
        .background {
            // On the answer itself a stat is a card of its own; in a card, a quiet tile;
            // in a card's columns, no box at all.
            if level == .answer { Surface() } else if !inTile { RoundedRectangle(cornerRadius: Theme.radius).fill(Theme.tile) }
        }
    }
}

/// A stat's change as its pill (the number with its unit) and what it's
/// compared with (render/html.rs change_parts): "+0.6 pts vs May" is
/// ("+0.6 pts", "vs May"); a short change with no number is all pill.
func statChangeParts(_ ch: String) -> (String, String) {
    let t = ch.trimmingCharacters(in: .whitespaces)
    let firstEnd = t.firstIndex(where: \.isWhitespace) ?? t.endIndex
    if !t[..<firstEnd].contains(where: { $0.isASCII && $0.isNumber }) {
        return t.count <= 16 ? (t, "") : ("", t)
    }
    let rest = t[firstEnd...].drop(while: \.isWhitespace)
    let unitEnd = rest.firstIndex(where: \.isWhitespace) ?? rest.endIndex
    let unit = rest[..<unitEnd].lowercased()
    let end = ["pts", "pt", "pp", "bps", "points", "%", "ms", "s", "x"].contains(unit) ? unitEnd : firstEnd
    return (String(t[..<end]), String(t[end...]).trimmingCharacters(in: .whitespaces))
}

struct Triangle: Shape {
    var down = false
    func path(in r: CGRect) -> Path {
        var p = Path()
        if down {
            p.move(to: CGPoint(x: r.minX, y: r.minY)); p.addLine(to: CGPoint(x: r.maxX, y: r.minY)); p.addLine(to: CGPoint(x: r.midX, y: r.maxY))
        } else {
            p.move(to: CGPoint(x: r.midX, y: r.minY)); p.addLine(to: CGPoint(x: r.maxX, y: r.maxY)); p.addLine(to: CGPoint(x: r.minX, y: r.maxY))
        }
        p.closeSubpath()
        return p
    }
}

struct BadgeView: View {
    let node: UINode
    var body: some View {
        let tone = node.attr("tone") ?? "neutral"
        let (fg, bg) = tone == "neutral" ? (Theme.ink2, Theme.surface) : Theme.tone(tone)
        HStack(alignment: .firstTextBaseline, spacing: 5) {
            if tone != "neutral" { Circle().fill(fg).frame(width: 6, height: 6).alignmentGuide(.firstTextBaseline) { $0[.bottom] - 1.5 } }
            inlineText(node.spans)
        }
        .typeScope(\.caption, weight: 600)
        .foregroundColor(fg)
        // A long badge wraps rather than being cut off.
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, 8).padding(.vertical, 2)
        .background(bg, in: RoundedRectangle(cornerRadius: Theme.radiusSmall))
        .overlay { if tone == "neutral" { RoundedRectangle(cornerRadius: Theme.radiusSmall).strokeBorder(Theme.line) } }
    }
}

struct ProgressBlock: View {
    let node: UINode
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown = false

    var body: some View {
        let max = Double(node.attr("max") ?? "") ?? 100
        let value = Double(node.attr("value") ?? "") ?? 0
        let tone = node.attr("tone")
        let pct = max > 0 ? min(Swift.max(value / max, 0), 1) : 0
        VStack(alignment: .leading, spacing: Tokens.s2) {
            HStack(alignment: .firstTextBaseline) {
                if let l = node.attr("label") { Text(l).type(\.callout, weight: 550).foregroundColor(Theme.ink2) }
                Spacer(minLength: Tokens.s3)
                Text("\(Int((pct * 100).rounded()))%").type(\.footnote).monospacedDigit().foregroundColor(Theme.ink3)
            }
            // A slim bar in the accent (or its tone), filling in when it arrives.
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(Theme.line)
                    Capsule().fill(tone == nil || tone == "neutral" ? Theme.accent : Theme.tone(tone).0).frame(width: g.size.width * (shown ? pct : 0))
                }
            }
            .frame(height: 6)
            .accessibilityElement()
            .accessibilityValue("\(Int((pct * 100).rounded())) percent")
        }
        .onAppear {
            if reduceMotion { shown = true } else { withAnimation(.timingCurve(0.2, 0.9, 0.25, 1, duration: 0.5)) { shown = true } }
        }
    }
}

struct AvatarView: View {
    let name: String
    let subtitle: String?
    let src: String?
    @Environment(\.morphMedia) private var media

    var body: some View {
        HStack(spacing: Tokens.s3) {
            Group {
                if let src, let url = media.url(src, width: 330) {
                    AsyncImage(url: url) { $0.resizable().scaledToFill() } placeholder: { initials }
                } else {
                    initials
                }
            }
            .frame(width: 40, height: 40)
            .clipShape(Circle())
            VStack(alignment: .leading, spacing: 0) {
                Text(name).type(\.body, weight: 600)
                if let subtitle { Text(subtitle).type(\.footnote).foregroundColor(Theme.ink3) }
            }
        }
    }

    private var initials: some View {
        let letters = name.split(separator: " ").compactMap(\.first).prefix(2).map(String.init).joined().uppercased()
        return ZStack {
            Theme.accentBg
            Text(letters).type(\.footnote, weight: 600).tracking(0.26).foregroundColor(Theme.accent)
        }
    }
}

struct GalleryView: View {
    let node: UINode
    @Environment(\.morphCompact) private var compact

    var body: some View {
        let images: [GalleryImage] = if case let .images(i) = node.data { i } else { [] }
        // Three across, two on a phone, as on the web: the photo, then its caption and credit.
        ColumnsLayout(perRow: compact ? 2 : 3, minWidth: 0, spacing: Tokens.s3, rowSpacing: Tokens.s4) {
            ForEach(Array(images.enumerated()), id: \.offset) { _, img in
                VStack(alignment: .leading, spacing: Tokens.s2) {
                    Photo(src: img.src, alt: img.alt, aspect: 4 / 3, width: 500)
                    if !img.caption.isEmpty {
                        GalleryCaption(spans: img.caption)
                    }
                    if !img.credit.isEmpty && img.src != "find" {
                        inlineText(img.credit).type(\.caption).foregroundColor(Theme.ink3).tint(Theme.ink3).fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            ForEach(node.children) { NodeView(node: $0) }
        }
    }
}

/// A gallery item's caption: a bold name leading it gets its own line.
struct GalleryCaption: View {
    let spans: [Span]
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            if case let .format("strong", name) = spans.first {
                Text(keepIDs(plainText(name))).type(\.callout, weight: 600).foregroundColor(Theme.ink)
                let rest = Array(spans.dropFirst())
                if !plainText(rest).trimmingCharacters(in: .whitespaces).isEmpty {
                    inlineText(rest).type(\.footnote).foregroundColor(Theme.ink2)
                }
            } else {
                inlineText(spans).type(\.footnote).foregroundColor(Theme.ink2)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

struct FollowUpsView: View {
    let node: UINode
    @Environment(\.morphAction) private var act

    var body: some View {
        let items: [[Span]] = if case let .list(i) = node.data { i } else { [] }
        FlowLayout(spacing: Tokens.s2) {
            ForEach(Array(items.enumerated()), id: \.offset) { _, q in
                Button { act(.ask(text: plainText(q), node: node.id)) } label: {
                    HStack(alignment: .firstTextBaseline, spacing: Tokens.s2) {
                        inlineText(q).type(\.callout).foregroundColor(Theme.ink).fixedSize(horizontal: false, vertical: true)
                        GlyphView(glyph: .arrow, size: 14).foregroundColor(Theme.ink3).alignmentGuide(.firstTextBaseline) { $0[.bottom] - 3 }
                    }
                    .padding(.leading, 12).padding(.trailing, 11).padding(.vertical, 6)
                    .background { Surface(radius: Theme.radiusControl).overlay(RoundedRectangle(cornerRadius: Theme.radiusControl).strokeBorder(Theme.line2)) }
                }
                .buttonStyle(PressStyle())
            }
        }
    }
}

/// A press: the control shrinks a little and springs back.
struct PressStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.97 : 1)
            .animation(.spring(duration: 0.12, bounce: 0.3), value: configuration.isPressed)
    }
}

struct ButtonView: View {
    let node: UINode
    @Environment(\.morphAction) private var act
    @Environment(\.openURL) private var openURL
    @Environment(FormState.self) private var form: FormState?

    var body: some View {
        let variant = node.attr("variant") ?? "primary"
        let size = node.attr("size") ?? "medium"
        let disabled = node.flag("disabled")
        Button {
            if let href = node.attr("href"), let url = URL(string: href) {
                openURL(url)
            } else if let ask = node.attr("ask"), !ask.isEmpty {
                act(.ask(text: ask, node: node.id))
            } else if let form {
                act(form.submit(button: plainText(node.spans)))
            } else {
                act(.ask(text: plainText(node.spans), node: node.id))
            }
        } label: {
            ButtonFace(label: inlineText(node.spans), icon: node.icon, variant: variant, size: size, disabled: disabled)
        }
        .buttonStyle(PressStyle())
        .disabled(disabled)
    }
}

/// How a button looks: ink for the main action, a bordered surface, the
/// accent as text, a danger tint; disabled reads as disabled (no ink, no shadow).
struct ButtonFace: View {
    let label: Text
    var icon: String? = nil
    var variant = "primary"
    var size = "medium"
    var disabled = false

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Theme.radiusControl)
        let fg: Color = switch (disabled, variant) {
        case (true, _): Theme.ink3
        case (_, "primary"): Theme.page
        case (_, "danger"): Theme.bad
        case (_, "tertiary"): Theme.accent
        default: Theme.ink
        }
        HStack(spacing: 6) {
            if let icon { IconView(path: icon, size: size == "large" ? 17.5 : size == "small" ? 14 : 15.5) }
            label
        }
        .typeScope(size == "small" ? \.footnote : size == "large" ? \.body : \.callout, weight: 600)
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, size == "small" ? 10 : size == "large" ? 20 : 14)
        .padding(.vertical, size == "small" ? 4 : size == "large" ? 11 : 8)
        // At least the usual height; a long label wraps onto a second line.
        .frame(minHeight: size == "small" ? 28 : size == "large" ? 44 : 36)
        .foregroundColor(fg)
        .background {
            if disabled {
                shape.fill(Theme.tile).overlay(shape.strokeBorder(Theme.line))
            } else {
                switch variant {
                case "primary": shape.fill(Theme.ink)
                case "danger": shape.fill(Theme.badBg)
                case "secondary": Surface(radius: Theme.radiusControl).overlay(shape.strokeBorder(Theme.line2))
                default: Color.clear
                }
            }
        }
        .contentShape(shape)
    }
}
