import Foundation
import CoreGraphics

/// Independent timing equations derived from the reference's observable recipes.
/// The clock uses elapsed time, never display-frame counts.
internal enum SXXWMotionCurve {
    case linear, standard, out, easeIn, easeOut, easeInOut, spring, dialog, ease, legacyDecelerate
    func value(_ fraction: CGFloat) -> CGFloat {
        switch self {
        case .linear: return min(1,max(0,fraction))
        case .legacyDecelerate: return Self.cubic(fraction,0,0,0.2,1)
        case .standard: return Self.cubic(fraction, 0.4, 0, 0.2, 1)
        case .out: return Self.cubic(fraction, 0.16, 1, 0.3, 1)
        case .easeIn: return Self.cubic(fraction, 0.42, 0, 1, 1)
        case .easeOut: return Self.cubic(fraction, 0, 0, 0.58, 1)
        case .easeInOut: return Self.cubic(fraction,0.42,0,0.58,1)
        case .spring: return Self.cubic(fraction, 0.34, 1.56, 0.64, 1)
        case .dialog: return Self.cubic(fraction, 0.32, 0.72, 0, 1)
        case .ease: return Self.cubic(fraction, 0.25, 0.1, 0.25, 1)
        }
    }
    private static func cubic(_ fraction: CGFloat, _ x1: CGFloat, _ y1: CGFloat, _ x2: CGFloat, _ y2: CGFloat) -> CGFloat {
        let x = min(1, max(0, fraction)); if x == 0 || x == 1 { return x }
        func component(_ t: CGFloat, _ a: CGFloat, _ b: CGFloat) -> CGFloat { 3 * (1-t) * (1-t) * t * a + 3 * (1-t) * t * t * b + t * t * t }
        var low: CGFloat = 0, high: CGFloat = 1
        for _ in 0..<24 { let mid = (low + high) / 2; if component(mid, x1, x2) < x { low = mid } else { high = mid } }
        return component((low + high) / 2, y1, y2)
    }
}
internal enum SXXWMotionTiming {
    static func lerp(_ a: CGFloat, _ b: CGFloat, _ p: CGFloat) -> CGFloat { a + (b-a) * p }
    static func checkbox(fromMark: CGFloat, fromScale: CGFloat, selected: Bool, elapsed: CGFloat) -> (mark: CGFloat, scale: CGFloat) {
        let delay: CGFloat = selected && fromMark == 0 ? 0.08 : 0
        let mark = lerp(fromMark, selected ? 1 : 0, (selected ? SXXWMotionCurve.out : .easeIn).value((elapsed-delay) / (selected ? 0.16 : 0.12)))
        let time = min(1, elapsed / 0.22), peak: CGFloat = selected ? 1.18 : 0.88
        let scale = time < 0.4 ? lerp(fromScale, peak, SXXWMotionCurve.out.value(time / 0.4)) : lerp(peak, 1, SXXWMotionCurve.out.value((time-0.4) / 0.6))
        return (mark, scale)
    }
    static func switchThumb(fromPosition: CGFloat, fromWidth: CGFloat, selected: Bool, small: Bool, fraction: CGFloat) -> (position: CGFloat, width: CGFloat) {
        let p = min(1, max(0, fraction)), diameter: CGFloat = small ? 12 : 18, peak: CGFloat = small ? 14 : 21
        let width = p < 0.45 ? lerp(fromWidth, peak, SXXWMotionCurve.out.value(p / 0.45)) : lerp(peak, diameter, SXXWMotionCurve.out.value((p-0.45) / 0.55))
        return (lerp(fromPosition, selected ? 1 : 0, SXXWMotionCurve.spring.value(p)), width)
    }
    static func rect(from: CGRect, to: CGRect, fraction: CGFloat) -> CGRect {
        let p = SXXWMotionCurve.spring.value(fraction)
        return CGRect(x: lerp(from.minX,to.minX,p), y: lerp(from.minY,to.minY,p), width: max(0,lerp(from.width,to.width,p)), height: max(0,lerp(from.height,to.height,p)))
    }
    static func modal(entering: Bool, fraction: CGFloat) -> (opacity: CGFloat, offset: CGFloat, scrim: CGFloat) {
        if entering {
            let progress = SXXWMotionCurve.dialog.value(fraction)
            return (progress, 1-progress, SXXWMotionCurve.ease.value(fraction * 0.22 / 0.16))
        }
        let progress = SXXWMotionCurve.easeIn.value(fraction)
        return (1-progress, 0.3 * progress, 1-SXXWMotionCurve.ease.value(fraction * 0.18 / 0.15))
    }
}

internal enum SXXWModalMotionRecipe {
    case centerDialog, panel, choiceSheet
    var entranceDuration: TimeInterval { self == .centerDialog ? 0.15 : self == .choiceSheet ? 0.25 : 0.22 }
    var exitDuration: TimeInterval { self == .centerDialog ? 0.15 : self == .choiceSheet ? 0.2 : 0.18 }
    func sample(entering: Bool, fraction: CGFloat) -> (opacity: CGFloat, offset: CGFloat, scrim: CGFloat) {
        switch self {
        case .panel: return SXXWMotionTiming.modal(entering: entering,fraction: fraction)
        case .centerDialog:
            let p = entering ? fraction : 1-fraction
            return (SXXWMotionCurve.easeOut.value(p),0,SXXWMotionCurve.ease.value(p))
        case .choiceSheet:
            let p = entering ? fraction : 1-fraction
            return (1,1-SXXWMotionCurve.legacyDecelerate.value(p),SXXWMotionCurve.ease.value(p))
        }
    }
}
internal enum SXXWMenuMotionTiming {
    static func sample(entering: Bool, fraction: CGFloat, count: Int) -> (opacity: CGFloat,width: CGFloat,height: CGFloat,rows: [CGFloat]) {
        let p = min(1,max(0,entering ? fraction : (1-fraction) / (2.0/3.0)))
        let unit = 1 / (CGFloat(count) + 1.5)
        func interval(_ begin: CGFloat,_ end: CGFloat) -> CGFloat { min(1,max(0,(p-begin)/(end-begin))) }
        return (interval(0,1.0/3.0),interval(0,unit),interval(0,max(unit,unit*CGFloat(count))), (0..<count).map { index in let start = CGFloat(index+1)*unit; return interval(start,min(1,start+1.5*unit)) })
    }
}
