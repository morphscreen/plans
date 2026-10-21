// Forms: every field writes its value, typed as spec/format.md says, into
// the form it's in; a Button inside the form submits them. What's typed so
// far is also the form's state {fields: {name: value}} in the answer's
// component store, so an agent can fill a form in.

import Observation
import SwiftUI

@Observable
public final class FormState {
    let node: UINode
    var values: [String: FieldValue] = [:]
    @ObservationIgnored weak var store: ComponentStore?

    init(node: UINode, store: ComponentStore? = nil) {
        self.node = node
        self.store = store
        seedFields(node.children)
        load(store?[node.id])
    }

    /// The starting values the model wrote into the form's fields, as a page
    /// sends them untouched (fields streaming in later seed themselves).
    private func seedFields(_ nodes: [UINode]) {
        for n in nodes where n.type != "Form" {
            if let v = startingValue(n) { seed(fieldName(n), v) }
            seedFields(n.children)
        }
    }

    /// The reader typed: kept, and reported as the form's state.
    func set(_ key: String, _ v: FieldValue) {
        guard values[key] != v else { return }
        values[key] = v
        store?.set(node.id, .object(["fields": .object(values.compactMapValues(\.state))]))
    }

    /// A field's starting value: kept, not reported.
    func seed(_ key: String, _ v: FieldValue) {
        if values[key] == nil { values[key] = v }
    }

    /// Fields set from outside (an agent's state).
    func load(_ state: JSONValue?) {
        for (k, v) in state?["fields"]?.object ?? [:] {
            if let f = FieldValue(state: v), values[k] != f { values[k] = f }
        }
    }

    func submit(button: String) -> Action {
        .submit(node: node.id, form: node.attr("name") ?? "", button: button, fields: values)
    }
}

/// A field's key in the submitted values: its name, or its label as a slug.
func fieldName(_ node: UINode) -> String {
    if let n = node.attr("name"), !n.isEmpty { return n }
    let label = (node.attr("label") ?? "field").lowercased()
    var out = "", dash = false
    for c in label {
        if c.isASCII && (c.isLetter || c.isNumber) {
            if dash && !out.isEmpty { out.append("-") }
            dash = false
            out.append(c)
        } else {
            dash = true
        }
    }
    return out
}

/// A field's value before the reader touches it, as the model wrote it (nil
/// when it starts empty): what the web sends for an untouched field.
func startingValue(_ n: UINode) -> FieldValue? {
    let v = n.attr("value")?.trimmingCharacters(in: .whitespaces) ?? ""
    switch n.type {
    case "Input", "TextArea", "Select", "Date", "Radio", "TimeSlots", "Combobox", "Time":
        return v.isEmpty ? nil : .text(v)
    case "Slider":
        let lo = Double(n.attr("min") ?? "0") ?? 0, hi = Double(n.attr("max") ?? "100") ?? 100
        return .number(min(max(Double(v) ?? lo, lo), max(hi, lo)))
    case "Checkboxes":
        let l = options(v)
        return l.isEmpty ? nil : .list(l)
    case "ToggleGroup":
        let l = options(v)
        return l.isEmpty ? nil : n.flag("multiple") ? .list(l) : .text(l[0])
    case "Switch":
        return .bool(n.flag("value"))
    case "RatingInput", "Stepper":
        return Double(v).map { .number($0) }
    default:
        return nil
    }
}

func options(_ v: String?) -> [String] {
    (v ?? "").split(separator: "|").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
}

struct FormView: View {
    let node: UINode
    @Environment(ComponentStore.self) private var store
    /// One FormState for the form's life, made on its first draw: the fields
    /// write their starting values into it as they appear, so it must be the
    /// same one a Button submits (a state made later lost them).
    @State private var holder = Holder()

    final class Holder {
        var state: FormState?
    }

    var body: some View {
        let state = holder.state ?? {
            let s = FormState(node: node, store: store)
            holder.state = s
            return s
        }()
        Children(nodes: node.children)
            .environment(state)
            .onChange(of: store[node.id]) { state.load(store[node.id]) }
    }
}

/// A label above a control, with an optional hint under it (Stripe's fields).
struct Labeled<Content: View, Trailing: View>: View {
    let label: String
    let hint: String?
    var required = false
    @ViewBuilder let content: Content
    /// Beside the label, at the right (a slider's value).
    @ViewBuilder var trailing: Trailing

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if !label.isEmpty {
                HStack(alignment: .firstTextBaseline, spacing: Tokens.s3) {
                    Text(label + (required ? " *" : "")).type(\.footnote, weight: 600).foregroundColor(Theme.ink).fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                    trailing
                }
            }
            content
            if let hint, !hint.isEmpty { Text(hint).type(\.caption).foregroundColor(Theme.ink3).fixedSize(horizontal: false, vertical: true) }
        }
    }
}

extension Labeled where Trailing == EmptyView {
    init(label: String, hint: String?, required: Bool = false, @ViewBuilder content: () -> Content) {
        self.init(label: label, hint: hint, required: required, content: content, trailing: { EmptyView() })
    }
}

/// A field's box: 40 points, the surface, a hairline, the accent and its ring when focused.
struct FieldBox: ViewModifier {
    var focused = false
    var height: CGFloat? = 40

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: Theme.radiusControl)
        content
            .font(Theme.font(\.callout, size: 14.5))
            .padding(.horizontal, 12)
            .frame(minHeight: height, alignment: .leading)
            .background(Theme.surface, in: shape)
            .overlay(shape.strokeBorder(focused ? Theme.accent : Theme.line2))
            .background(shape.stroke(Theme.accent.opacity(focused ? 0.22 : 0), lineWidth: 3).padding(-1.5))
            .animation(.easeOut(duration: Tokens.fast), value: focused)
    }
}

/// The value on a picker field, its mark at the right.
struct PickField: View {
    let text: String
    let placeholder: Bool
    var glyph: Glyph = .chevron
    var open = false

    var body: some View {
        HStack(spacing: Tokens.s2) {
            Text(text).foregroundColor(placeholder ? Theme.ink3 : Theme.ink).lineLimit(1).monospacedDigit()
            Spacer(minLength: 0)
            GlyphView(glyph: glyph, size: 16).foregroundColor(Theme.ink3).rotationEffect(.degrees(glyph == .chevron && open ? 180 : 0))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .modifier(FieldBox(focused: open))
        .contentShape(Rectangle())
    }
}

struct FieldView: View {
    let node: UINode
    @Environment(FormState.self) private var form: FormState?
    /// A field outside any form keeps its own value.
    @State private var own: FieldValue?
    @FocusState private var focused: Bool
    @State private var open = false

    private var key: String { fieldName(node) }
    private var value: FieldValue? { form?.values[key] ?? own }

    private func set(_ v: FieldValue) {
        if let form { form.set(key, v) } else { own = v }
    }

    private func seed(_ v: FieldValue) {
        if let form { form.seed(key, v) } else if own == nil { own = v }
    }

    private var text: Binding<String> {
        Binding(get: { if case let .text(t) = value { return t }; return "" }, set: { set(.text($0)) })
    }
    private var on: Binding<Bool> {
        Binding(get: { if case let .bool(b) = value { return b }; return false }, set: { set(.bool($0)) })
    }
    private var chosen: Set<String> {
        if case let .list(l) = value { return Set(l) }
        return []
    }

    var body: some View {
        let label = node.attr("label") ?? ""
        let hint = node.attr("hint")
        // As on the web, a field's label carries no mark for required (the form checks on sending).
        Group {
            switch node.type {
            case "Input":
                Labeled(label: label, hint: hint) {
                    TextField("", text: text, prompt: Text(node.attr("placeholder") ?? "").foregroundColor(Theme.ink3))
                        .textFieldStyle(.plain)
                        .focused($focused)
                        .modifier(FieldBox(focused: focused))
                        #if os(iOS)
                        .keyboardType(keyboard)
                        .textInputAutocapitalization(node.attr("type") == "email" || node.attr("type") == "url" ? .never : .sentences)
                        #endif
                }
                .onAppear { if let v = node.attr("value"), !v.isEmpty { seed(.text(v)) } }
            case "TextArea":
                Labeled(label: label, hint: hint) {
                    TextField("", text: text, prompt: Text(node.attr("placeholder") ?? "").foregroundColor(Theme.ink3), axis: .vertical)
                        .lineLimit(Int(node.attr("rows") ?? "3") ?? 3, reservesSpace: true)
                        .textFieldStyle(.plain)
                        .lineSpacing(21.75 - 18.85)
                        .focused($focused)
                        .padding(.vertical, 9)
                        .modifier(FieldBox(focused: focused, height: nil))
                }
                .onAppear { if let v = node.attr("value"), !v.isEmpty { seed(.text(v)) } }
            case "Select":
                // Our own menu over the field, as the web SDK draws it: the chosen one checked in the accent.
                let opts = options(node.attr("options"))
                Labeled(label: label, hint: hint) {
                    Menu {
                        ForEach(opts, id: \.self) { o in
                            Button { set(.text(o)) } label: {
                                if text.wrappedValue == o { Label(o, systemImage: "checkmark") } else { Text(o) }
                            }
                        }
                    } label: {
                        PickField(text: text.wrappedValue.isEmpty ? (node.attr("placeholder") ?? "Choose") : text.wrappedValue, placeholder: text.wrappedValue.isEmpty)
                    }
                    .menuStyle(.button)
                    .buttonStyle(.plain)
                    .menuIndicator(.hidden)
                }
                .onAppear { if let v = node.attr("value"), !v.isEmpty { seed(.text(v)) } }
            case "Date":
                let date = Binding<Date>(get: {
                    if case let .text(t) = value, let d = ISO8601DateFormatter.date(t) { return d }
                    return Date()
                }, set: { set(.text(ISO8601DateFormatter.string(from: $0, timeZone: .current, formatOptions: [.withFullDate]))) })
                let shown: String? = if case let .text(t) = value, let d = ISO8601DateFormatter.date(t) { d.formatted(.dateTime.day().month(.abbreviated).year()) } else { nil }
                Labeled(label: label, hint: hint) {
                    // The field shows the day; the month opens under it, the picked day in the accent.
                    Button { open.toggle() } label: {
                        PickField(text: shown ?? (node.attr("placeholder") ?? "Pick a date"), placeholder: shown == nil, glyph: .calendar, open: open)
                    }
                    .buttonStyle(.plain)
                    .popover(isPresented: $open) {
                        DatePicker("", selection: date, displayedComponents: .date)
                            .datePickerStyle(.graphical).labelsHidden().tint(Theme.accent)
                            .padding(10).frame(width: 300)
                    }
                }
                .onAppear { if let v = node.attr("value"), !v.isEmpty { seed(.text(v)) } }
            case "Slider":
                let lo = Double(node.attr("min") ?? "0") ?? 0, hi = Double(node.attr("max") ?? "100") ?? 100
                let current: Double = if case let .number(n) = value { min(max(n, lo), hi) } else { lo }
                Labeled(label: label, hint: hint, content: {
                    if hi > lo {
                        RangeSlider(value: Binding(get: { current }, set: { set(.number($0)) }), range: lo...hi, step: max(Double(node.attr("step") ?? "1") ?? 1, (hi - lo) / 10_000))
                        HStack { Text(node.attr("min") ?? ""); Spacer(); Text(node.attr("max") ?? "") }
                            .type(\.footnote).foregroundColor(Theme.ink3).monospacedDigit()
                    } else {
                        RangeSlider(value: .constant(0), range: 0...1, step: 1).disabled(true)
                    }
                }, trailing: {
                    // The value beside the label, as the web shows it.
                    Text(formatNumber(current)).type(\.footnote, weight: 650).foregroundColor(Theme.ink).monospacedDigit()
                })
                .onAppear { seed(.number(min(max(Double(node.attr("value") ?? "") ?? lo, lo), max(hi, lo)))) }
            case "Checkboxes":
                Labeled(label: label, hint: hint) {
                    VStack(alignment: .leading, spacing: Tokens.s2) {
                        ForEach(options(node.attr("options")), id: \.self) { o in
                            Choice(label: o, on: chosen.contains(o), round: false) {
                                var c = chosen
                                if c.contains(o) { c.remove(o) } else { c.insert(o) }
                                set(.list(options(node.attr("options")).filter(c.contains)))
                            }
                        }
                    }
                }
                .onAppear { let v = options(node.attr("value")); if !v.isEmpty { seed(.list(v)) } }
            case "Radio":
                Labeled(label: label, hint: hint) {
                    VStack(alignment: .leading, spacing: Tokens.s2) {
                        ForEach(options(node.attr("options")), id: \.self) { o in
                            Choice(label: o, on: text.wrappedValue == o, round: true) { set(.text(o)) }
                        }
                    }
                }
                .onAppear { if let v = node.attr("value"), !v.isEmpty { seed(.text(v)) } }
            case "Switch":
                Button { on.wrappedValue.toggle() } label: {
                    HStack(spacing: Tokens.s3) {
                        Text(label).type(\.callout).foregroundColor(Theme.ink).fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 0)
                        SwitchMark(on: on.wrappedValue)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(.isToggle)
                .accessibilityValue(on.wrappedValue ? "On" : "Off")
                .onAppear { seed(.bool(node.flag("value"))) }
            default:
                EmptyView()
            }
        }
    }

    #if os(iOS)
    private var keyboard: UIKeyboardType {
        switch node.attr("type") {
        case "email": return .emailAddress
        case "number": return .decimalPad
        case "tel": return .phonePad
        case "url": return .URL
        default: return .default
        }
    }
    #endif
}

/// A number as a person writes it: whole when it is, else up to two decimals.
func formatNumber(_ v: Double) -> String {
    v.rounded() == v ? String(Int(v)) : String(format: "%.2f", v).replacingOccurrences(of: #"\.?0+$"#, with: "", options: .regularExpression)
}

/// A checkbox or radio as the web draws them: an 18-point box (a circle for a
/// radio) that fills with the accent, its check (or ring) in the accent's ink.
struct ChoiceMark: View {
    let on: Bool
    let round: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let shape = round ? AnyShape(Circle()) : AnyShape(RoundedRectangle(cornerRadius: 5))
        ZStack {
            shape.fill(on ? Theme.accent : Theme.surface)
            shape.stroke(on ? Theme.accent : Theme.line2, lineWidth: 1.5).padding(0.75)
            if round {
                Circle().fill(Theme.surface).padding(4).opacity(on ? 1 : 0)
            } else {
                // The check draws in from its first point (a morph from nothing).
                MarkView(from: point(Marks.check, at: CGPoint(x: 5, y: 12.5)), to: Marks.check, t: on ? 1 : 0, size: 12, weight: 3)
                    .foregroundColor(Theme.accentInk)
            }
        }
        .frame(width: 18, height: 18)
        .animation(reduceMotion ? nil : .morph, value: on)
    }
}

struct Choice: View {
    let label: String
    let on: Bool
    let round: Bool
    let tap: () -> Void

    var body: some View {
        Button(action: tap) {
            HStack(spacing: 10) {
                ChoiceMark(on: on, round: round)
                Text(keepIDs(label)).type(\.callout).foregroundColor(Theme.ink).fixedSize(horizontal: false, vertical: true)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? [.isSelected] : [])
    }
}

/// A switch: a 38 by 22 track, the accent when on, a white knob that springs across.
struct SwitchMark: View {
    let on: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack(alignment: on ? .trailing : .leading) {
            Capsule().fill(on ? Theme.accent : Theme.line2)
            Circle().fill(Color.white).frame(width: 16, height: 16).shadow(color: .black.opacity(0.25), radius: 1, y: 1).padding(3)
        }
        .frame(width: 38, height: 22)
        .animation(reduceMotion ? nil : .spring(duration: Tokens.slow, bounce: 0.2), value: on)
    }
}

/// A slider as the web draws it: a 4-point track filled with the accent to an
/// 18-point thumb ringed in the accent.
struct RangeSlider: View {
    @Binding var value: Double
    let range: ClosedRange<Double>
    let step: Double
    @Environment(\.isEnabled) private var enabled
    @State private var dragging = false

    var body: some View {
        GeometryReader { g in
            let w = g.size.width - 18
            let f = range.upperBound > range.lowerBound ? (value - range.lowerBound) / (range.upperBound - range.lowerBound) : 0
            ZStack(alignment: .leading) {
                Capsule().fill(Theme.line2).frame(height: 4).padding(.horizontal, 9)
                Capsule().fill(Theme.accent).frame(width: 9 + w * f, height: 4)
                Circle().fill(Theme.surface)
                    .overlay(Circle().strokeBorder(Theme.accent, lineWidth: 2))
                    .depth(in: Circle())
                    .frame(width: 18, height: 18)
                    .scaleEffect(dragging ? 1.12 : 1)
                    .offset(x: w * f)
                    .animation(.spring(duration: Tokens.fast, bounce: 0.3), value: dragging)
            }
            .frame(height: 20)
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0).onChanged { d in
                guard enabled else { return }
                dragging = true
                let raw = range.lowerBound + min(max((d.location.x - 9) / max(w, 1), 0), 1) * (range.upperBound - range.lowerBound)
                value = min(max((raw / step).rounded() * step, range.lowerBound), range.upperBound)
            }.onEnded { _ in dragging = false })
        }
        .frame(height: 20)
        .accessibilityElement()
        .accessibilityValue(formatNumber(value))
        .accessibilityAdjustableAction { dir in
            value = dir == .increment ? min(value + step, range.upperBound) : max(value - step, range.lowerBound)
        }
    }
}

extension ISO8601DateFormatter {
    /// A date written as yyyy-MM-dd.
    static func date(_ s: String) -> Date? {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withFullDate]
        f.timeZone = .current
        return f.date(from: s)
    }
}
