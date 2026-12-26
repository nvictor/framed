import CoreGraphics
import Foundation

/// A saved ratio and size for one app. See `docs/app-preferences.md` for the
/// file format.
struct AppPreference: Codable, Equatable {
    /// App name as macOS reports it for the app's windows.
    var name: String
    /// Aspect ratio, such as `16:9`.
    var ratio: String
    /// Share of the display's usable width, such as `61.8%`.
    var size: String
    /// Size in points on the display in use when the preference was saved.
    /// Framed only writes these, for tools that want absolute numbers.
    var width: Int?
    var height: Int?

    /// `nil` when another tool wrote a ratio Framed does not offer.
    var ratioPreset: AspectRatioPreset? { AspectRatioPreset(rawValue: ratio) }

    /// `nil` when another tool wrote a size Framed does not offer.
    var sizePreset: ScreenWidthRatioPreset? { ScreenWidthRatioPreset(rawValue: size) }

    /// Shirt size, or the raw value when Framed does not offer the size.
    var sizeTitle: String { sizePreset?.title ?? size }
}

extension AppPreference {
    init(name: String, ratio: AspectRatioPreset, size: ScreenWidthRatioPreset, windowSize: CGSize) {
        self.init(
            name: name,
            ratio: ratio.rawValue,
            size: size.rawValue,
            width: Int(windowSize.width.rounded()),
            height: Int(windowSize.height.rounded())
        )
    }
}
