import ApplicationServices
import XCTest
@testable import Framed

@MainActor
final class WindowResizerTests: XCTestCase {
    private let target = CGSize(width: 1134, height: 638)

    func testWindowAlreadyNearTargetIsAccepted() {
        // Apps like Terminal snap to whole rows and columns, so they settle
        // near the target and stay there when the same size is applied again.
        let snapped = CGSize(width: 1130, height: 634)

        XCTAssertEqual(resolve(original: snapped) { _ in snapped }, snapped)
    }

    func testWindowNearTargetIsAcceptedWhenSnappingSkewsTheRatio() {
        let snapped = CGSize(width: 1138, height: 633)

        XCTAssertEqual(resolve(original: snapped) { _ in snapped }, snapped)
    }

    func testWindowThatIgnoresTheResizeStillFails() {
        let stuck = CGSize(width: 800, height: 600)

        XCTAssertNil(resolve(original: stuck) { _ in stuck })
    }

    func testWindowThatTakesTheTargetSizeSucceeds() {
        XCTAssertEqual(resolve(original: CGSize(width: 800, height: 600)) { $0 }, target)
    }

    private func resolve(original: CGSize, observed: (CGSize) -> CGSize) -> CGSize? {
        WindowResizer().resolvedSize(
            originalSize: original,
            targetSize: target,
            preset: .sixteenByNine,
            visibleArea: CGRect(x: 0, y: 0, width: 1512, height: 840),
            windowName: "Test",
            write: { (.success, observed($0)) }
        )
    }
}
