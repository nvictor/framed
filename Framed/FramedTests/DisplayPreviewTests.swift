import XCTest
@testable import Framed

final class DisplayPreviewTests: XCTestCase {
    private let visibleArea = CGRect(x: 0, y: 25, width: 2000, height: 1000)

    func testWidthRatioSizesWindowFromDisplayWidth() {
        let preview = DisplayPreview.make(
            windowFrame: CGRect(x: 100, y: 100, width: 300, height: 300),
            visibleArea: visibleArea,
            preset: .sixteenByNine,
            widthRatio: 0.5
        )

        XCTAssertEqual(preview.windowSize.width, 1000)
        XCTAssertEqual(preview.windowSize.height, 563)
        XCTAssertEqual(preview.windowFraction.width, 0.5, accuracy: 0.001)
    }

    func testCurrentWidthKeepsWindowWidth() {
        let preview = DisplayPreview.make(
            windowFrame: CGRect(x: 100, y: 100, width: 800, height: 300),
            visibleArea: visibleArea,
            preset: .fourByThree,
            widthRatio: nil
        )

        XCTAssertEqual(preview.windowSize, CGSize(width: 800, height: 600))
    }

    func testTallRatioIsCappedByDisplayHeight() {
        let preview = DisplayPreview.make(
            windowFrame: nil,
            visibleArea: visibleArea,
            preset: .nineBySixteen,
            widthRatio: 0.95
        )

        XCTAssertEqual(preview.windowSize.height, 1000, accuracy: 2)
        XCTAssertEqual(preview.windowFraction.height, 1, accuracy: 0.01)
        XCTAssertLessThan(preview.windowFraction.width, 0.3)
    }

    func testNoWindowAndCurrentWidthFallsBackToHalfTheDisplay() {
        let preview = DisplayPreview.make(
            windowFrame: nil,
            visibleArea: visibleArea,
            preset: .sixteenByNine,
            widthRatio: nil
        )

        XCTAssertEqual(preview.windowFraction.width, 0.5, accuracy: 0.001)
    }

    func testEmptyDisplayYieldsZeroFraction() {
        let preview = DisplayPreview(displaySize: .zero, windowSize: CGSize(width: 10, height: 10))

        XCTAssertEqual(preview.windowFraction, .zero)
    }
}
