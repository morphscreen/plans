// Generated from spec/marks.json by `node spec/marks.ts`: edit that file, not this one.

import CoreGraphics

/// The marks components morph between, as polylines on a 24-point grid (MarkShape draws and morphs them).
enum Marks {
    static let check: [[CGPoint]] = [[.init(x: 5, y: 12.5), .init(x: 7.25, y: 14.75), .init(x: 9.5, y: 17)], [.init(x: 9.5, y: 17), .init(x: 14.25, y: 12.25), .init(x: 19, y: 7.5)]]
    static let cross: [[CGPoint]] = [[.init(x: 6.5, y: 6.5), .init(x: 12, y: 12), .init(x: 17.5, y: 17.5)], [.init(x: 17.5, y: 6.5), .init(x: 12, y: 12), .init(x: 6.5, y: 17.5)]]
    static let plus: [[CGPoint]] = [[.init(x: 12, y: 5), .init(x: 12, y: 12), .init(x: 12, y: 19)], [.init(x: 5, y: 12), .init(x: 12, y: 12), .init(x: 19, y: 12)]]
    static let minus: [[CGPoint]] = [[.init(x: 12, y: 12), .init(x: 12, y: 12), .init(x: 12, y: 12)], [.init(x: 5, y: 12), .init(x: 12, y: 12), .init(x: 19, y: 12)]]
    static let sheet: [[CGPoint]] = [[.init(x: 9, y: 9), .init(x: 19, y: 9), .init(x: 19, y: 19)], [.init(x: 19, y: 19), .init(x: 9, y: 19), .init(x: 9, y: 9)]]
    static let arc: [[CGPoint]] = [[.init(x: 12, y: 4), .init(x: 17.7, y: 6.3), .init(x: 20, y: 12)], [.init(x: 20, y: 12), .init(x: 17.7, y: 17.7), .init(x: 12, y: 20)]]
    /// Filled: their lines close.
    static let play: [[CGPoint]] = [[.init(x: 8, y: 5.5), .init(x: 12.5, y: 8.3), .init(x: 12.5, y: 15.7), .init(x: 8, y: 18.5)], [.init(x: 12.5, y: 8.3), .init(x: 18.5, y: 12), .init(x: 18.5, y: 12), .init(x: 12.5, y: 15.7)]]
    static let pause: [[CGPoint]] = [[.init(x: 7, y: 5.5), .init(x: 10.5, y: 5.5), .init(x: 10.5, y: 18.5), .init(x: 7, y: 18.5)], [.init(x: 13.5, y: 5.5), .init(x: 17, y: 5.5), .init(x: 17, y: 18.5), .init(x: 13.5, y: 18.5)]]
}
