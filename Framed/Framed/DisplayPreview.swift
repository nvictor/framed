import CoreGraphics

/// The proportions drawn by the popover's display preview: how large the
/// resized window will be relative to the usable area of its display.
struct DisplayPreview: Equatable {
    /// Size of the display's usable area, in points.
    let displaySize: CGSize
    /// Size the window will have after resizing, in points.
    let windowSize: CGSize

    /// Window size as a share of the display size, each axis in `0...1`.
    var windowFraction: CGSize {
        guard displaySize.width > 0, displaySize.height > 0 else {
            return .zero
        }

        return CGSize(
            width: min(1, windowSize.width / displaySize.width),
            height: min(1, windowSize.height / displaySize.height)
        )
    }

    /// Mirrors the sizing rules in `WindowResizer.performResize`.
    ///
    /// `windowFrame` and `visibleArea` are in Core Graphics coordinates. Pass
    /// `nil` for `windowFrame` when no window is selected.
    static func make(
        windowFrame: CGRect?,
        visibleArea: CGRect,
        preset: AspectRatioPreset,
        widthRatio: CGFloat
    ) -> DisplayPreview {
        let resized = WindowResizeMath.resizedFrameForWidthRatio(
            windowFrame ?? visibleArea,
            preset: preset,
            widthRatio: widthRatio,
            visibleArea: visibleArea
        )

        return DisplayPreview(displaySize: visibleArea.size, windowSize: resized.size)
    }
}
