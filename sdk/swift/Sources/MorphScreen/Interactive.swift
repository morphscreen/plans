// The interactive pack in SwiftUI (roadmap Q7): a quiz that marks answers
// and reports the score, flashcards that flip, a poll, a checklist with
// progress, and what-if sliders whose results are worked out as they move.
// State lives here on the device; what the reader did goes back as actions.

import SwiftUI

/// A What-if formula's value (the core's postfix tokens, crate::formula).
func evaluate(_ rpn: [String], _ value: (String) -> Double?) -> Double? {
    var st: [Double] = []
    for t in rpn {
        switch t {
        case "+", "-", "*", "/", "^", "%", "min", "max":
            guard let b = st.popLast(), let a = st.popLast() else { return nil }
            if (t == "/" || t == "%") && b == 0 { return nil }
            switch t {
            case "+": st.append(a + b)
            case "-": st.append(a - b)
            case "*": st.append(a * b)
            case "/": st.append(a / b)
            case "%": st.append(a.truncatingRemainder(dividingBy: b))
            case "^": st.append(pow(a, b))
            case "min": st.append(Swift.min(a, b))
            default: st.append(Swift.max(a, b))
            }
        case "neg", "round", "floor", "ceil", "abs", "sqrt":
            guard let a = st.popLast() else { return nil }
            switch t {
            case "neg": st.append(-a)
            case "round": st.append((a).rounded(.toNearestOrAwayFromZero))
            case "floor": st.append(a.rounded(.down))
            case "ceil": st.append(a.rounded(.up))
            case "abs": st.append(Swift.abs(a))
            default: st.append(a.squareRoot())
            }
        default:
            if let n = Double(t) { st.append(n) } else if let v = value(t) { st.append(v) } else { return nil }
        }
    }
    guard st.count == 1, let v = st.first, v.isFinite else { return nil }
    return v
}

/// A Result's number as the core writes it (a currency sign in front, other units after).
func resultText(_ v: Double?, unit: String, decimals: Int?) -> String {
    guard let v else { return "\u{2014}" }
    let d = Swift.min(decimals ?? (v.rounded(.down) == v ? 0 : 2), 6)
    let f = NumberFormatter()
    f.numberStyle = .decimal
    f.locale = Locale(identifier: "en_US")
    f.minimumFractionDigits = d
    f.maximumFractionDigits = d
    let num = f.string(from: NSNumber(value: Swift.abs(v))) ?? "\(Swift.abs(v))"
    let sign = v < 0 ? "\u{2212}" : ""
    let u = unit.trimmingCharacters(in: .whitespaces)
    if u.isEmpty { return sign + num }
    if ["$", "\u{20ac}", "\u{a3}", "\u{20b9}", "\u{a5}"].contains(u) { return sign + u + num }
    return u == "%" ? "\(sign)\(num)%" : "\(sign)\(num) \(u)"
}

/// A slider's name in formulas: its name, or its label as one word ("Unit price ($)" is unit_price).
func sliderName(_ n: UINode) -> String {
    if let name = n.attr("name")?.trimmingCharacters(in: .whitespaces), !name.isEmpty { return name }
    var out = ""
    for c in (n.attr("label") ?? "").lowercased() {
        if c.isLetter || c.isNumber { out.append(c) } else if !out.isEmpty && out.last != "_" { out.append("_") }
    }
    while out.hasSuffix("_") { out.removeLast() }
    return out
}

/// A quiz's, flashcards' or checklist's title line.
private func title(_ t: String?) -> some View {
    Group { if let t, !t.isEmpty { Text(keepIDs(t)).type(\.headline).fixedSize(horizontal: false, vertical: true).padding(.bottom, Tokens.s3) } }
}

/// Choices the model lettered itself ("A. Stomata", "b) Xylem", "(C) Phloem"),
/// without their letters when every choice has the next one, since the rows
/// draw their own keys (the core's interactive::strip_keys).
func stripKeys(_ items: [[Span]]) -> [[Span]] {
    func keyLen(_ s: String, _ k: Int) -> Int? {
        guard k < 26 else { return nil }
        let up = Character(UnicodeScalar(65 + k)!), low = Character(UnicodeScalar(97 + k)!)
        let t = s.drop(while: \.isWhitespace)
        let paren = t.first == "("
        var rest = paren ? t.dropFirst() : t
        guard let l = rest.first, l == up || l == low else { return nil }
        rest = rest.dropFirst()
        if paren { guard rest.first == ")" else { return nil } } else { guard let c = rest.first, ".):".contains(c) else { return nil } }
        rest = rest.dropFirst()
        guard rest.first == " " else { return nil }
        return s.count - rest.drop(while: { $0 == " " }).count
    }
    let all = (2...26).contains(items.count) && items.enumerated().allSatisfy { k, it in
        if case let .text(t) = it.first { return keyLen(t, k) != nil }
        return false
    }
    guard all else { return items }
    return items.enumerated().map { k, it in
        var it = it
        if case let .text(t) = it.first, let n = keyLen(t, k) { it[0] = .text(String(t.dropFirst(n))) }
        return it
    }
}

/// How a keyed row stands: open to choose, chosen (a vote), or marked right or wrong.
enum RowMark { case none, chosen, right, wrong }

/// A choice row (Duolingo's and Typeform's): a lettered key, the words; chosen
/// in the accent's tint, right in green, wrong in red, the key morphing into a
/// check or a cross.
struct KeyRow: View {
    let key: Int
    let spans: [Span]
    let mark: RowMark
    var dim = false
    var share: Double? = nil
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shake: CGFloat = 0

    var body: some View {
        let (border, fill, keyFill): (Color, Color, Color) = switch mark {
        case .none: (Theme.line, Theme.surface, .clear)
        case .chosen: (Theme.accent, Theme.accentBg, Theme.accent)
        case .right: (Theme.good, Theme.goodBg, Theme.good)
        case .wrong: (Theme.bad, Theme.badBg, Theme.bad)
        }
        let shape = RoundedRectangle(cornerRadius: Theme.radius)
        HStack(spacing: Tokens.s3) {
            ZStack {
                RoundedRectangle(cornerRadius: Theme.radiusControl).fill(keyFill)
                RoundedRectangle(cornerRadius: Theme.radiusControl).strokeBorder(mark == .none ? Theme.line2 : keyFill, lineWidth: 1.5)
                if mark == .none {
                    Text(String(UnicodeScalar(65 + min(key, 25))!)).font(Theme.font(\.mono, weight: 600, size: 12)).foregroundColor(Theme.ink2)
                } else {
                    // The letter gives way to a check or a cross that grows out of its middle.
                    let shape = mark == .wrong ? Marks.cross : Marks.check
                    MarkView(from: point(shape), to: shape, t: 1, size: 26, weight: 2.4 * 24 / 26)
                        .foregroundColor(mark == .chosen ? Theme.accentInk : Theme.surface)
                        .transition(reduceMotion ? .identity : .modifier(active: MarkGrow(t: 0), identity: MarkGrow(t: 1)))
                }
            }
            .frame(width: 26, height: 26)
            inlineText(spans).type(\.body, weight: 520).foregroundColor(Theme.ink).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            if let share { Text("\(Int((share * 100).rounded()))%").type(\.footnote, weight: 600).foregroundColor(Theme.ink2).monospacedDigit() }
        }
        .padding(.horizontal, 14).padding(.vertical, 11)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(fill, in: shape)
        .overlay(shape.strokeBorder(border, lineWidth: 1.5))
        .opacity(dim ? 0.55 : 1)
        .offset(x: shake)
        .contentShape(shape)
        .animation(reduceMotion ? nil : .easeOut(duration: Tokens.base), value: mark)
        .onChange(of: mark) { _, m in
            // A wrong pick shakes once, as on the web.
            guard m == .wrong, !reduceMotion else { return }
            Task { @MainActor in
                for x in [-5.0, 4, -2, 0] as [CGFloat] {
                    withAnimation(.easeInOut(duration: 0.08)) { shake = x }
                    try? await Task.sleep(nanoseconds: 80_000_000)
                }
            }
        }
    }
}

/// A key's mark growing from its middle: the morph from a point to the check or cross.
struct MarkGrow: ViewModifier, Animatable {
    var t: CGFloat
    var animatableData: CGFloat {
        get { t }
        set { t = newValue }
    }
    func body(content: Content) -> some View { content.scaleEffect(max(t, 0.01)).opacity(Double(min(1, t * 2))) }
}

struct QuizView: View {
    let node: UINode
    @Environment(\.morphAction) private var act
    @Environment(ComponentStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var questions: [UINode] { node.children.filter { $0.type == "Question" } }

    /// Each question's chosen answer, from the state {answers: [index or null]}.
    private var picked: [String: Int] {
        let a = store[node.id]?["answers"]?.array ?? []
        var out: [String: Int] = [:]
        for (k, q) in questions.enumerated() where k < a.count {
            if let n = a[k].number { out[q.id] = Int(n) }
        }
        return out
    }

    private func choices(_ q: UINode) -> ([[Span]], Int?) {
        if case let .choices(items, answer) = q.data { return (stripKeys(items), answer) }
        return ([], nil)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            title(node.attr("title"))
            VStack(alignment: .leading, spacing: Tokens.s6) {
                ForEach(questions) { q in question(q) }
            }
            if !questions.isEmpty, picked.count == questions.count {
                ScoreLine(got: score, total: questions.count).padding(.top, Tokens.s5)
            }
        }
    }

    private func question(_ q: UINode) -> some View {
        let (items, answer) = choices(q)
        let chosen = picked[q.id]
        return VStack(alignment: .leading, spacing: Tokens.s2) {
            Text(keepIDs(q.attr("text") ?? "")).type(\.title3, weight: 640).fixedSize(horizontal: false, vertical: true).padding(.bottom, Tokens.s3 - Tokens.s2)
            ForEach(Array(items.enumerated()), id: \.offset) { k, it in
                let mark: RowMark = chosen == nil ? .none : k == answer ? .right : k == chosen ? (answer == nil ? .chosen : .wrong) : .none
                Button { choose(q, k) } label: {
                    KeyRow(key: k, spans: it, mark: mark, dim: chosen != nil && mark == .none)
                }
                .buttonStyle(PressStyle())
                .disabled(chosen != nil)
                .accessibilityAddTraits(chosen == k ? [.isSelected] : [])
            }
            if chosen != nil {
                // Marked, the reason shows as a panel under the choices.
                let right = answer.flatMap { items.indices.contains($0) ? items[$0] : nil }
                let why = q.attr("explain").flatMap { $0.isEmpty ? nil : $0 }
                if right != nil || why != nil {
                    ((right.map { inlineText($0).fontWeight(.semibold).foregroundColor(Theme.ink) + Text(why == nil ? "" : " \u{b7} ") } ?? Text("")) + Text(keepIDs(why ?? "")))
                        .type(\.callout).foregroundColor(Theme.ink2).fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 14).padding(.vertical, Tokens.s3)
                        .background(Theme.tile, in: RoundedRectangle(cornerRadius: Theme.radius))
                        .padding(.top, Tokens.s3 - Tokens.s2)
                        .transition(.opacity.combined(with: .offset(y: -4)))
                }
            }
        }
    }

    private var score: Int {
        let p = picked
        return questions.filter { q in choices(q).1.map { p[q.id] == $0 } ?? false }.count
    }

    private func choose(_ q: UINode, _ k: Int) {
        guard picked[q.id] == nil else { return }
        var now = picked
        now[q.id] = k
        morphing(reduceMotion, .morph) {
            store.set(node.id, .object(["answers": .array(questions.map { now[$0.id].map { .number(Double($0)) } ?? .null })]))
        }
        guard now.count == questions.count else { return }
        let answers = questions.map { q -> QuizAnswer in
            let (items, answer) = choices(q)
            let c = now[q.id] ?? 0
            return QuizAnswer(question: q.attr("text") ?? "", choice: items.indices.contains(c) ? plainText(items[c]) : "", right: answer.map { $0 == c })
        }
        act(.quiz(node: node.id, score: score, total: questions.count, answers: answers))
    }
}

/// "2 of 3 right" beside a ring that fills to the score.
struct ScoreLine: View {
    let got: Int
    let total: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var filled: CGFloat = 0

    var body: some View {
        HStack(spacing: Tokens.s4) {
            ZStack {
                Circle().stroke(Theme.line, lineWidth: 6)
                Circle().trim(from: 0, to: filled * CGFloat(got) / CGFloat(max(total, 1)))
                    .stroke(Theme.accent, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            }
            .frame(width: 48, height: 48)
            .padding(4)
            .accessibilityHidden(true)
            Text("\(got) of \(total) right").type(\.title3, weight: 600)
        }
        .onAppear { morphing(reduceMotion, .spring(duration: 0.6, bounce: 0)) { filled = 1 } }
    }
}

/// A bar and "n of m done" (a checklist's, the flashcards' known count).
struct ProgressLine: View {
    let done: Int
    let total: Int
    let words: String
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: Tokens.s3) {
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(Theme.line)
                    Capsule().fill(Theme.accent).frame(width: g.size.width * CGFloat(done) / CGFloat(max(total, 1)))
                }
            }
            .frame(maxWidth: 240).frame(height: 6)
            Text(words).type(\.footnote).foregroundColor(Theme.ink3).monospacedDigit().fixedSize()
        }
        .animation(reduceMotion ? nil : .spring(duration: Tokens.slow, bounce: 0), value: done)
        .padding(.bottom, Tokens.s3)
    }
}

struct FlashcardsView: View {
    let node: UINode
    @Environment(\.morphAction) private var act
    @Environment(ComponentStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var flipped: Set<Int> = []

    /// The cards the reader knows, from the state {known: [index]}.
    private var known: Set<Int> { Set(store[node.id]?["known"]?.indices ?? []) }

    var body: some View {
        let rows: [[String]] = if case let .table(_, r) = node.data { r.filter { !$0.isEmpty } } else { [] }
        VStack(alignment: .leading, spacing: 0) {
            title(node.attr("title"))
            ProgressLine(done: known.count, total: rows.count, words: "\(known.count) of \(rows.count) known")
            // Every card as tall as the tallest one turned over, so turning one moves nothing.
            ColumnsLayout(perRow: 3, minWidth: 180, spacing: Tokens.s3) {
                ForEach(Array(rows.enumerated()), id: \.offset) { k, r in
                    card(k, front: r[0], back: r.dropFirst().joined(separator: " \u{b7} "))
                        .background { card(k, front: r[0], back: r.dropFirst().joined(separator: " \u{b7} "), open: true).hidden() }
                }
            }
        }
    }

    private func card(_ k: Int, front: String, back: String, open forced: Bool? = nil) -> some View {
        let open = forced ?? flipped.contains(k)
        let isKnown = known.contains(k) && forced == nil
        return VStack(spacing: 0) {
            if open {
                Text(keepIDs(plainText(parseInline(front)))).type(\.footnote, weight: 500).foregroundColor(Theme.ink3).multilineTextAlignment(.center)
                    .padding(.horizontal, Tokens.s4).padding(.top, Tokens.s4)
                inlineText(parseInline(back)).type(\.body).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding(.horizontal, Tokens.s4).padding(.top, Tokens.s2).padding(.bottom, Tokens.s3)
                HStack(spacing: Tokens.s2) {
                    Button { mark(k, true) } label: { ButtonFace(label: Text("Got it"), variant: "secondary", size: "small") }.buttonStyle(PressStyle())
                    Button { mark(k, false) } label: { ButtonFace(label: Text("Again"), variant: "secondary", size: "small") }.buttonStyle(PressStyle())
                }
                .padding(.horizontal, Tokens.s3).padding(.bottom, Tokens.s3)
            } else {
                inlineText(parseInline(front)).type(\.body, weight: 600).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                    .padding(Tokens.s4)
                    .frame(maxWidth: .infinity, minHeight: 112, maxHeight: .infinity)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 112)
        .background {
            if isKnown { RoundedRectangle(cornerRadius: Theme.radius).fill(Theme.goodBg) } else { Surface() }
        }
        .contentShape(Rectangle())
        .rotation3DEffect(.degrees(forced == nil && flipping == k ? -80 : 0), axis: (x: 0, y: 1, z: 0), perspective: 0.5)
        .onTapGesture { if forced == nil { turn(k) } }
        .accessibilityAddTraits(.isButton)
        .accessibilityHint(open ? "" : "Turns the card over")
    }

    @State private var flipping: Int?

    /// Turned over in place: the card swings in from the side, as on the web.
    private func turn(_ k: Int) {
        if reduceMotion {
            if flipped.contains(k) { flipped.remove(k) } else { flipped.insert(k) }
            return
        }
        var t = Transaction()
        t.disablesAnimations = true
        withTransaction(t) {
            flipping = k
            if flipped.contains(k) { flipped.remove(k) } else { flipped.insert(k) }
        }
        withAnimation(.timingCurve(0.2, 0.9, 0.25, 1, duration: 0.26)) { flipping = nil }
    }

    private func mark(_ k: Int, _ knew: Bool) {
        var known = self.known
        if knew { known.insert(k) } else { known.remove(k) }
        morphing(reduceMotion, .snappy(duration: 0.2)) {
            store.set(node.id, .object(["known": .array(known.sorted().map { .number(Double($0)) })]))
            flipped.remove(k)
        }
        let rows: [[String]] = if case let .table(_, r) = node.data { r.filter { !$0.isEmpty } } else { [] }
        act(.state(node: node.id, name: "known", value: known.sorted().compactMap { rows.indices.contains($0) ? rows[$0][0] : nil }))
    }
}

struct PollView: View {
    let node: UINode
    @Environment(\.morphAction) private var act
    @Environment(ComponentStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// The reader's vote, from the state {vote: option or null}.
    private var vote: String? { store[node.id]?["vote"]?.string }

    var body: some View {
        let options = (node.attr("options") ?? "").split(separator: "|").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        VStack(alignment: .leading, spacing: Tokens.s2) {
            Text(keepIDs(node.attr("label") ?? "")).type(\.title3, weight: 640).fixedSize(horizontal: false, vertical: true).padding(.bottom, Tokens.s3 - Tokens.s2)
            ForEach(Array(options.enumerated()), id: \.offset) { k, o in
                Button {
                    morphing(reduceMotion) { store.set(node.id, .object(["vote": .string(o)])) }
                    act(.vote(node: node.id, name: node.attr("name") ?? "", choice: o))
                } label: { KeyRow(key: k, spans: [.text(o)], mark: vote == o ? .chosen : .none) }
                .buttonStyle(PressStyle())
                .disabled(vote != nil)
                .accessibilityAddTraits(vote == o ? [.isSelected] : [])
            }
            if let vote {
                HStack(spacing: Tokens.s2) {
                    Text("You voted for \(vote).").type(\.footnote).foregroundColor(Theme.ink2)
                    Button { morphing(reduceMotion) { store.set(node.id, .object(["vote": .null])) } } label: {
                        ButtonFace(label: Text("Change vote"), variant: "tertiary", size: "small")
                    }
                    .buttonStyle(PressStyle())
                }
            }
        }
    }
}

struct ChecklistView: View {
    let node: UINode
    @Environment(\.morphAction) private var act
    @Environment(ComponentStore.self) private var store

    var body: some View {
        let items: [CheckItem] = if case let .checks(i) = node.data { i } else { [] }
        // Ticked items, from the state {done: [index]}; until there is one, as the model wrote them.
        let marked = store[node.id]?["done"].map { Set($0.indices) }
        let state = items.indices.map { marked?.contains($0) ?? items[$0].done }
        VStack(alignment: .leading, spacing: 0) {
            title(node.attr("title"))
            ProgressLine(done: state.filter { $0 }.count, total: items.count, words: "\(state.filter { $0 }.count) of \(items.count) done")
            VStack(alignment: .leading, spacing: 2) {
                ForEach(Array(items.enumerated()), id: \.offset) { k, it in
                    let on = state.indices.contains(k) && state[k]
                    Button {
                        var s = state
                        s[k].toggle()
                        store.set(node.id, .object(["done": .array(s.indices.filter { s[$0] }.map { .number(Double($0)) })]))
                        act(.state(node: node.id, name: node.attr("name") ?? "", value: items.indices.filter { s[$0] }.map { plainText(items[$0].spans) }))
                    } label: {
                        HStack(spacing: Tokens.s3) {
                            ChoiceMark(on: on, round: false)
                            inlineText(it.spans).strikethrough(on, color: Theme.line2).type(\.body).foregroundColor(on ? Theme.ink3 : Theme.ink).fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(.vertical, 7)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityValue(on ? "done" : "not done")
                }
            }
        }
    }
}

struct WhatIfView: View {
    let node: UINode
    @Environment(ComponentStore.self) private var store

    /// Where the sliders are, from the state {values: {name: number}}.
    private var values: [String: Double] { (store[node.id]?["values"]?.object ?? [:]).compactMapValues(\.number) }

    private func move(_ name: String, _ v: Double, _ sliders: [UINode]) {
        var all: [String: JSONValue] = [:]
        for s in sliders {
            let n = sliderName(s)
            all[n] = .number(n == name ? v : values[n] ?? Double(s.attr("value") ?? s.attr("min") ?? "") ?? 0)
        }
        store.set(node.id, .object(["values": .object(all)]))
    }

    var body: some View {
        let sliders = node.children.filter { $0.type == "Slider" }
        let results = node.children.filter { $0.type == "Result" }
        VStack(alignment: .leading, spacing: 0) {
            title(node.attr("title"))
            VStack(alignment: .leading, spacing: Tokens.s4) {
                ForEach(sliders) { s in
                    let name = sliderName(s)
                    let lo = Double(s.attr("min") ?? "") ?? 0, hi = Double(s.attr("max") ?? "") ?? 100
                    let step = Double(s.attr("step") ?? "") ?? 1
                    let start = Double(s.attr("value") ?? "") ?? lo
                    let v = values[name] ?? start
                    Labeled(label: keepIDs(s.attr("label") ?? name), hint: nil, content: {
                        RangeSlider(value: Binding(get: { v }, set: { move(name, $0, sliders) }), range: lo...Swift.max(hi, lo + step), step: step)
                        HStack { Text(formatNumber(lo)); Spacer(); Text(formatNumber(hi)) }.type(\.footnote).foregroundColor(Theme.ink3).monospacedDigit()
                    }, trailing: {
                        Text(formatNumber(v)).type(\.footnote, weight: 650).foregroundColor(Theme.ink).monospacedDigit()
                    })
                }
                VStack(alignment: .leading, spacing: Tokens.s2) {
                    ForEach(results) { r in
                        let rpn: [String] = if case let .formula(t, _) = r.data { t } else { [] }
                        let value = evaluate(rpn) { name in
                            if let s = sliders.first(where: { sliderName($0).lowercased() == name.lowercased() }) {
                                return values[sliderName(s)] ?? Double(s.attr("value") ?? s.attr("min") ?? "")
                            }
                            return nil
                        }
                        HStack(alignment: .firstTextBaseline, spacing: Tokens.s3) {
                            Text(keepIDs(r.attr("label") ?? "")).type(\.callout).foregroundColor(Theme.ink2)
                            Spacer(minLength: 0)
                            Text(resultText(value, unit: r.attr("unit") ?? "", decimals: Int(r.attr("decimals") ?? "")))
                                .font(Theme.font(\.title2, weight: 650, size: 22)).tracking(-0.33).monospacedDigit()
                                .contentTransition(.numericText())
                                .animation(.snappy(duration: 0.15), value: value)
                        }
                    }
                }
                .padding(.top, Tokens.s3)
                .overlay(alignment: .top) { Rectangle().fill(Theme.line).frame(height: 1) }
            }
        }
    }
}
