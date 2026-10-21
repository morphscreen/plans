// Morphs (roadmap M2, the web's Q11 morphs): one mark becomes another point by
// point (spec/marks.json, Marks.swift), on a spring that settles in about a
// quarter of a second, as the web's motion.dev spring does. Under reduced
// motion every morph is a plain swap.

import SwiftUI

/// A mark between two shapes: `t` 0 draws `from`, 1 draws `to`, anything
/// between blends every point. Animating `t` is the morph.
struct MarkShape: Shape {
    var from: [[CGPoint]]
    var to: [[CGPoint]]
    var t: CGFloat
    /// Filled marks (play, pause) close their lines.
    var closed = false

    var animatableData: CGFloat {
        get { t }
        set { t = newValue }
    }

    func path(in rect: CGRect) -> Path {
        let k = min(rect.width, rect.height) / 24
        let ox = rect.minX + (rect.width - 24 * k) / 2, oy = rect.minY + (rect.height - 24 * k) / 2
        var p = Path()
        for (i, line) in from.enumerated() where i < to.count {
            for (j, a) in line.enumerated() where j < to[i].count {
                let b = to[i][j]
                let q = CGPoint(x: ox + (a.x + (b.x - a.x) * t) * k, y: oy + (a.y + (b.y - a.y) * t) * k)
                if j == 0 { p.move(to: q) } else { p.addLine(to: q) }
            }
            if closed { p.closeSubpath() }
        }
        return p
    }
}

/// A mark collapsed to one point (what a mark grows out of).
func point(_ shape: [[CGPoint]], at c: CGPoint = CGPoint(x: 12, y: 12)) -> [[CGPoint]] {
    shape.map { $0.map { _ in c } }
}

extension Animation {
    /// The morph spring: settled in about 0.24 s, a little bounce (the web's play()).
    static let morph = Animation.spring(duration: 0.24, bounce: 0.12)
    /// Data arriving (a count, a bar, a sweep): longer, no bounce.
    static let arrive = Animation.spring(duration: 0.5, bounce: 0)
}

/// `withAnimation`, or a plain change under reduced motion.
func morphing(_ reduce: Bool, _ animation: Animation = .morph, _ change: () -> Void) {
    if reduce {
        var t = Transaction()
        t.disablesAnimations = true
        withTransaction(t, change)
    } else {
        withAnimation(animation, change)
    }
}

/// A stroked mark, 2 points wide on its 24-point grid, round ends.
struct MarkView: View {
    var from: [[CGPoint]]
    var to: [[CGPoint]]
    var t: CGFloat
    var size: CGFloat = 16
    var weight: CGFloat = 2
    var closed = false

    var body: some View {
        let shape = MarkShape(from: from, to: to, t: t, closed: closed)
        Group {
            if closed { shape.fill() } else { shape.stroke(style: StrokeStyle(lineWidth: weight * size / 24, lineCap: .round, lineJoin: .round)) }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}
