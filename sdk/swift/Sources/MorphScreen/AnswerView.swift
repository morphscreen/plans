// AnswerView: the answer, natively. Containers lay out their children as the
// ops arrive; each node redraws only when it changes.

import SwiftUI

/// What the app gets when the user acts (spec/format.md, "Actions").
public enum Action: Sendable {
    case ask(text: String, node: String)
    case submit(node: String, form: String, button: String, fields: [String: FieldValue])
    /// A Quiz finished: the score and each answer (right is nil where the quiz had no key).
    case quiz(node: String, score: Int, total: Int, answers: [QuizAnswer])
    case vote(node: String, name: String, choice: String)
    /// What the reader has done so far (a Checklist's ticks, the cards they know): kept, not a new turn.
    case state(node: String, name: String, value: [String])
}

public struct QuizAnswer: Sendable, Equatable {
    public let question: String
    public let choice: String
    public let right: Bool?
}

public enum FieldValue: Sendable, Equatable {
    case text(String)
    case number(Double)
    case bool(Bool)
    case list([String])
    case files([URL])
    case photos([Data])
    case location(lat: Double, lng: Double, accuracy: Double)
}

/// An app's own component: its attributes and the text the model put inside.
public struct CustomProps {
    public let attrs: Attrs
    public let text: String
    public let node: UINode
}

public typealias CustomView = (CustomProps) -> AnyView

struct ActionKey: EnvironmentKey {
    static let defaultValue: (Action) -> Void = { _ in }
}

struct CustomKey: EnvironmentKey {
    static let defaultValue: [String: CustomView] = [:]
}

struct InTileKey: EnvironmentKey {
    static let defaultValue = false
}

struct CompactKey: EnvironmentKey {
    static let defaultValue = false
}

/// Where a block sits: on the answer itself, or inside a card, section or cell.
enum Level { case answer, inside }

struct LevelKey: EnvironmentKey {
    static let defaultValue = Level.answer
}

struct FollowsDetailsKey: EnvironmentKey {
    static let defaultValue = false
}

/// The type step running text takes where it sits (body; a callout's or a step's smaller one).
struct StepEnvKey: EnvironmentKey {
    static let defaultValue: Theme.StepKey = \.body
}

extension EnvironmentValues {
    var morphAction: (Action) -> Void {
        get { self[ActionKey.self] }
        set { self[ActionKey.self] = newValue }
    }
    var morphCustom: [String: CustomView] {
        get { self[CustomKey.self] }
        set { self[CustomKey.self] = newValue }
    }
    /// Inside a Columns cell: sections become tiles, stats lose their own tile.
    var morphInTile: Bool {
        get { self[InTileKey.self] }
        set { self[InTileKey.self] = newValue }
    }
    /// The answer is phone-narrow (under 520 points): cards and the page keep less room.
    var morphCompact: Bool {
        get { self[CompactKey.self] }
        set { self[CompactKey.self] = newValue }
    }
    var morphLevel: Level {
        get { self[LevelKey.self] }
        set { self[LevelKey.self] = newValue }
    }
    var morphFollowsDetails: Bool {
        get { self[FollowsDetailsKey.self] }
        set { self[FollowsDetailsKey.self] = newValue }
    }
    var morphStep: Theme.StepKey {
        get { self[StepEnvKey.self] }
        set { self[StepEnvKey.self] = newValue }
    }
}

public struct AnswerView: View {
    let answer: Answer
    let components: [String: CustomView]
    let onAction: (Action) -> Void
    let media: MediaPolicy
    @State private var compact = false

    /// `media` is where images may load from: the API's media origin and the
    /// app's own hosts. Any other image shows its description.
    public init(_ answer: Answer, components: [String: CustomView] = [:], media: MediaPolicy = MediaPolicy(), onAction: @escaping (Action) -> Void = { _ in }) {
        self.answer = answer
        self.components = components
        self.media = media
        self.onAction = onAction
    }

    public var body: some View {
        Children(nodes: answer.root.children)
            .environment(\.morphAction, onAction)
            .environment(\.morphCustom, components)
            .environment(\.morphMedia, media)
            .environment(\.morphCompact, compact)
            .environment(\.morphAnswer, answer)
            .environment(answer.components)
            .foregroundColor(Theme.ink)
            .tint(Theme.accent)
            .typeScope(\.body)
            .frame(maxWidth: .infinity, alignment: .leading)
            .onGeometryChange(for: Bool.self) { $0.size.width < 520 } action: { compact = $0 }
    }
}

let buttonTypes: Set<String> = ["Button", "AddToCalendar", "Share"]
private let runningText: Set<String> = ["p", "ul", "ol"]

/// A node's children, spaced as the web spaces them: blocks 24 apart on the
/// answer, 16 inside a card; running text 12; a heading with more room above
/// than below; a section after other content behind a hairline; consecutive
/// Buttons in one row. `spacing` sets one gap for all (a callout's lines).
struct Children: View {
    let nodes: [UINode]
    var spacing: CGFloat? = nil
    @Environment(\.morphLevel) private var level
    @Environment(\.morphInTile) private var inTile

    private var groups: [[UINode]] {
        var out: [[UINode]] = []
        for n in nodes {
            if buttonTypes.contains(n.type), let last = out.last, let t = last.first?.type, buttonTypes.contains(t) {
                out[out.count - 1].append(n)
            } else {
                out.append([n])
            }
        }
        return out
    }

    /// The gap above `next`, which follows `prev`.
    private func gap(_ prev: UINode, _ next: UINode) -> CGFloat {
        if let spacing { return spacing }
        // Details one after another share a hairline.
        if prev.type == "Details" && next.type == "Details" { return 0 }
        if next.type == "h" { return level == .answer ? Tokens.s6 : Tokens.s5 }
        if prev.type == "h" { return Tokens.s2 }
        if runningText.contains(prev.type) && runningText.contains(next.type) { return Tokens.s3 }
        return level == .answer ? Tokens.s5 : Tokens.s4
    }

    /// A section (a Card inside a card) after other content gets a hairline and more room.
    private func ruled(_ n: UINode, first: Bool) -> Bool {
        spacing == nil && !first && !inTile && n.type == "Card" && n.cardDepth > 0
    }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let gs = groups
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(gs.enumerated()), id: \.element.first!.id) { k, g in
                Group {
                    if buttonTypes.contains(g.first!.type) {
                        FlowLayout(spacing: Tokens.s2, centred: true) { ForEach(g) { NodeView(node: $0) } }
                    } else if ruled(g[0], first: k == 0) {
                        VStack(alignment: .leading, spacing: Tokens.s5) {
                            Rectangle().fill(Theme.line).frame(height: 1)
                            NodeView(node: g[0])
                        }
                    } else {
                        NodeView(node: g[0])
                    }
                }
                .padding(.top, k == 0 ? 0 : ruled(g[0], first: false) ? Tokens.s5 : gap(gs[k - 1].last!, g[0]))
                .environment(\.morphFollowsDetails, k > 0 && g[0].type == "Details" && gs[k - 1].last!.type == "Details")
                // Each block arrives the same way: it fades in and rises 4 points.
                .transition(reduceMotion ? .identity : .opacity.combined(with: .offset(y: 4)))
            }
        }
        .animation(reduceMotion ? nil : .snappy(duration: Tokens.base), value: nodes.count)
    }
}

struct NodeView: View {
    let node: UINode
    @Environment(\.morphCustom) private var custom

    var body: some View {
        switch node.type {
        case "p": Paragraph(node: node)
        case "h": Heading(node: node)
        case "ul", "ol": ListBlock(node: node)
        case "table": TableBlock(node: node)
        case "code": CodeBlock(node: node)
        case "quote": inlineText(node.spans).italic().type(\.body).foregroundColor(Theme.ink2).padding(.leading, Tokens.s5).fixedSize(horizontal: false, vertical: true)
        case "hr": Rectangle().fill(Theme.line).frame(height: 1)
        case "group": Children(nodes: node.children)
        case "Card": CardView(node: node)
        case "Columns": ColumnsView(node: node)
        case "Tabs": TabsView(node: node)
        case "Tab": Children(nodes: node.children)
        case "Details": DetailsView(node: node)
        case "Steps": StepsView(node: node)
        case "Callout": CalloutView(node: node)
        case "Stat": StatView(node: node)
        case "Badge": BadgeView(node: node)
        case "Progress": ProgressBlock(node: node)
        case "Avatar": AvatarView(name: node.attr("name") ?? "", subtitle: node.attr("subtitle"), src: node.attr("src"))
        case "Gallery": GalleryView(node: node)
        case "Chart": ChartView(node: node)
        case "FollowUps": FollowUpsView(node: node)
        case "Form": FormView(node: node)
        case "Input", "TextArea", "Select", "Date", "Slider", "Checkboxes", "Radio", "Switch": FieldView(node: node)
        case "Button": ButtonView(node: node)
        case "Map": MapBlock(node: node)
        case "Camera", "Scan", "Location", "File": DeviceField(node: node)
        case _ where packComponents.contains(node.type): PackView(node: node)
        default:
            if let make = custom[node.type] {
                make(CustomProps(attrs: node.attrs, text: plainText(node.spans), node: node))
            } else {
                Facts(node: node)
            }
        }
    }
}

// MARK: - Markdown blocks

struct Paragraph: View {
    let node: UINode
    @Environment(\.morphAction) private var act
    @Environment(\.morphStep) private var step

    var body: some View {
        VStack(alignment: .leading, spacing: Tokens.s2) {
            let words = !plainText(node.spans.filter { if case .image = $0 { false } else { true } }).trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            if let ask = askTarget(node.spans) {
                Button { act(.ask(text: ask, node: node.id)) } label: { inlineText(node.spans).multilineTextAlignment(.leading) }
                    .buttonStyle(.plain)
            } else if words {
                // A readable line length (about 70 characters) in a wide card.
                inlineText(node.spans).type(step).fixedSize(horizontal: false, vertical: true).frame(maxWidth: 620, alignment: .leading)
            }
            ForEach(Array(inlineImages(node.spans).enumerated()), id: \.offset) { _, img in
                Photo(src: img.src, alt: img.alt, credit: img.credit)
            }
        }
    }
}

struct Heading: View {
    let node: UINode
    var body: some View {
        // The core sets the level to show (cards around it, no skipped levels).
        let level = Int(node.attr("level") ?? "1") ?? 1
        let step: Theme.StepKey = switch level {
        case 1: \.title
        case 2: \.title2
        case 3: \.title3
        default: \.headline
        }
        inlineText(node.spans).type(step).fixedSize(horizontal: false, vertical: true)
            .accessibilityAddTraits(.isHeader)
    }
}

struct ListBlock: View {
    let node: UINode
    @Environment(\.morphStep) private var step
    var body: some View {
        VStack(alignment: .leading, spacing: Tokens.s1) {
            ForEach(Array(node.children.enumerated()), id: \.element.id) { k, li in
                let task = li.attr("task")
                HStack(alignment: .firstTextBaseline, spacing: task == nil ? 6 : 10) {
                    switch task {
                    case "done", "open": TaskBox(done: task == "done").alignmentGuide(.firstTextBaseline) { $0[.bottom] - 3.5 }
                    default:
                        Text(node.type == "ol" ? "\(k + 1)." : "\u{2022}").monospacedDigit().foregroundColor(Theme.ink3)
                            .frame(minWidth: node.type == "ol" ? 14 : 10, alignment: .trailing)
                    }
                    inlineText(li.spans)
                        .strikethrough(task == "done", color: Theme.line2)
                        .type(step)
                        .foregroundColor(task == "done" ? Theme.ink3 : Theme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }
}

/// A task's box: checked when done, filled with the accent and its check in the accent's ink.
struct TaskBox: View {
    let done: Bool
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 5).fill(done ? Theme.accent : Theme.surface)
            RoundedRectangle(cornerRadius: 5).strokeBorder(done ? Theme.accent : Theme.line2, lineWidth: 1.5)
            if done { GlyphView(glyph: .check, size: 12, weight: 3).foregroundColor(Theme.accentInk) }
        }
        .frame(width: 16, height: 16)
    }
}

struct TableBlock: View {
    let node: UINode
    @Environment(\.morphInTile) private var inTile
    @State private var width: CGFloat = 0

    var body: some View {
        let align: [Bool] = if case let .align(a) = node.data { a } else { [] }
        let rows = node.children
        // A quiet header band, hairlines between body rows, numbers right-aligned;
        // the table spans its block and scrolls sideways rather than squeezing words.
        let pad: (h: CGFloat, v: CGFloat) = inTile ? (8, 6) : (Tokens.s3, 9)
        ScrollView(.horizontal, showsIndicators: false) {
            Grid(alignment: .leading, horizontalSpacing: 0, verticalSpacing: 0) {
                ForEach(Array(rows.enumerated()), id: \.element.id) { r, row in
                    GridRow {
                        ForEach(Array(row.children.enumerated()), id: \.element.id) { k, cell in
                            let right = k < align.count && align[k]
                            Group {
                                if r == 0 {
                                    inlineText(cell.spans).type(\.caption, weight: 550).foregroundColor(Theme.ink3).lineLimit(1)
                                        .padding(.horizontal, pad.h).padding(.vertical, 8)
                                } else {
                                    inlineText(cell.spans).type(inTile ? \.footnote : \.callout)
                                        .fixedSize(horizontal: false, vertical: true)
                                        .padding(.horizontal, pad.h).padding(.vertical, pad.v)
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: right ? .trailing : .leading)
                            .gridColumnAlignment(right ? .trailing : .leading)
                        }
                    }
                    .background { if r == 0 { RoundedRectangle(cornerRadius: Theme.radiusControl).fill(Theme.tile) } }
                    if r > 0 && r < rows.count - 1 { Rectangle().fill(Theme.line).frame(height: 1).gridCellUnsizedAxes(.horizontal) }
                }
            }
            .monospacedDigit()
            .frame(minWidth: width, alignment: .leading)
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
    }
}

struct CodeBlock: View {
    let node: UINode
    var body: some View {
        // Every line, as written: code scrolls sideways, never wraps, and never
        // stops at a height its parent proposed (in a Tab it was cut to two lines).
        ScrollView(.horizontal, showsIndicators: false) {
            Text(plainText(node.spans)).type(\.mono).fixedSize(horizontal: true, vertical: true).textSelection(.enabled)
                .padding(.horizontal, Tokens.s4).padding(.vertical, Tokens.s3)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.tile, in: RoundedRectangle(cornerRadius: Theme.radius))
        .overlay(RoundedRectangle(cornerRadius: Theme.radius).strokeBorder(Theme.line))
    }
}

/// A component with no view here: its attributes as a list, then its content.
struct Facts: View {
    let node: UINode
    var body: some View {
        let listed = node.attrs.compactMap { k, v in v.string.map { (k, $0) } }.filter { !$0.1.isEmpty }.sorted { $0.0 < $1.0 }
        VStack(alignment: .leading, spacing: Tokens.s2) {
            if !listed.isEmpty {
                Grid(alignment: .leading, horizontalSpacing: Tokens.s4, verticalSpacing: Tokens.s1) {
                    ForEach(listed, id: \.0) { k, v in
                        GridRow {
                            Text(k).foregroundColor(Theme.ink3)
                            Text(v).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                .typeScope(\.callout)
            }
            if !node.spans.isEmpty { inlineText(node.spans) }
            Children(nodes: node.children)
        }
    }
}
