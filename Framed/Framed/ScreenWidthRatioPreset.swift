import CoreGraphics
import Foundation

/// Raw values are the shares saved in the preferences file and user defaults.
/// People see `title` instead.
enum ScreenWidthRatioPreset: String, CaseIterable, Identifiable {
    case half = "50%"
    case goldenRatio = "61.8%"
    case seventyFive = "75%"
    case ninetyFive = "95%"

    static let `default` = ScreenWidthRatioPreset.goldenRatio

    var id: String { rawValue }

    /// Shirt size shown in the interface.
    var title: String {
        switch self {
        case .half:
            return "S"
        case .goldenRatio:
            return "M"
        case .seventyFive:
            return "L"
        case .ninetyFive:
            return "XL"
        }
    }

    /// The exact share, for tooltips and VoiceOver.
    var detail: String { "\(rawValue) of screen width" }

    var ratio: CGFloat {
        switch self {
        case .half:
            return 0.5
        case .goldenRatio:
            return 0.618
        case .seventyFive:
            return 0.75
        case .ninetyFive:
            return 0.95
        }
    }
}
