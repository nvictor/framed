import XCTest
@testable import Framed

@MainActor
final class AppPreferenceStoreTests: XCTestCase {
    private var directory: URL!
    private var store: AppPreferenceStore!

    override func setUp() async throws {
        directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        store = AppPreferenceStore(fileURL: directory.appending(path: "nested/preferences.yaml"))
    }

    override func tearDown() async throws {
        try? FileManager.default.removeItem(at: directory)
    }

    func testMissingFileLoadsNoPreferences() throws {
        XCTAssertEqual(try store.load(), [])
    }

    func testWritesTheDocumentedFormat() throws {
        _ = try store.save(preference("Safari", .sixteenByNine, .goldenRatio))

        XCTAssertEqual(try contents(), """
        version: 1
        apps:
        - name: Safari
          ratio: '16:9'
          size: 61.8%
          width: 934
          height: 525

        """)
    }

    func testEveryRatioAndSizeRoundTrips() throws {
        for ratio in AspectRatioPreset.allCases {
            for size in ScreenWidthRatioPreset.allCases {
                _ = try store.save(preference("Notes", ratio, size))
                let loaded = try XCTUnwrap(store.load().first)

                XCTAssertEqual(loaded.ratioPreset, ratio)
                XCTAssertEqual(loaded.sizePreset, size)
            }
        }
    }

    func testAppNamesThatLookLikeOtherYAMLTypesRoundTrip() throws {
        let names = ["1Password", "42", "No", "Café: Pro #1", "- dash", "日本語"]
        for name in names {
            _ = try store.save(preference(name, .oneByOne, .half))
        }

        XCTAssertEqual(Set(try store.load().map(\.name)), Set(names))
    }

    func testSavingAgainReplacesTheAppAndRemoveDeletesIt() throws {
        _ = try store.save(preference("Safari", .sixteenByNine, .half))
        _ = try store.save(preference("Notes", .oneByOne, .half))
        let saved = try store.save(preference("Safari", .fourByThree, .seventyFive))

        XCTAssertEqual(saved.map(\.name), ["Notes", "Safari"])
        XCTAssertEqual(saved.last?.ratioPreset, .fourByThree)
        XCTAssertEqual(try store.remove(name: "Safari").map(\.name), ["Notes"])
        XCTAssertEqual(try store.load().map(\.name), ["Notes"])
    }

    func testReadsHandWrittenEntriesAndKeepsUnsupportedValues() throws {
        try write("version: 1\napps:\n  - {name: Safari, ratio: 16:9, size: 75%}\n  - {name: TV, ratio: '21:9', size: 80%}\n")

        let loaded = try store.save(preference("Notes", .oneByOne, .half))

        let safari = try XCTUnwrap(loaded.first { $0.name == "Safari" })
        XCTAssertEqual(safari.ratioPreset, .sixteenByNine)
        XCTAssertNil(safari.width)
        let tv = try XCTUnwrap(try store.load().first { $0.name == "TV" })
        XCTAssertEqual(tv.ratio, "21:9")
        XCTAssertNil(tv.ratioPreset)
        XCTAssertNil(tv.sizePreset)
        XCTAssertEqual(tv.sizeTitle, "80%")
    }

    func testUnreadableFilesAreNeverOverwritten() throws {
        for text in ["apps: [oops", "version: 2\napps: []\n"] {
            try write(text)

            XCTAssertThrowsError(try store.save(preference("Safari", .oneByOne, .half)))
            XCTAssertEqual(try contents(), text)
        }
    }

    func testModelRecallsSavedPreferenceWhenSelectingApps() throws {
        let suite = "FramedTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        _ = try store.save(preference("Saved App", .threeByFour, .ninetyFive))
        let model = FramedMenuModel(userDefaults: defaults, preferenceStore: store)
        let saved = group("Saved App", id: 1)
        let other = group("Other App", id: 2)
        model.visibleWindowGroups = [saved, other]

        model.selectGroup(other)
        model.selectPreset(.fourByThree)
        model.selectWidthRatio(.half)
        XCTAssertFalse(model.isSelectionSaved)

        model.selectGroup(saved)
        XCTAssertEqual(model.selectedPreset, .threeByFour)
        XCTAssertEqual(model.selectedWidthRatio, .ninetyFive)
        XCTAssertTrue(model.isSelectionSaved)

        model.selectGroup(other)
        XCTAssertEqual(model.selectedPreset, .fourByThree)
        XCTAssertEqual(model.selectedWidthRatio, .half)

        model.savePreferenceForSelectedGroup()
        XCTAssertTrue(model.isSelectionSaved)
        XCTAssertEqual(try store.load().map(\.name), ["Other App", "Saved App"])
    }

    private func preference(
        _ name: String,
        _ ratio: AspectRatioPreset,
        _ size: ScreenWidthRatioPreset
    ) -> AppPreference {
        AppPreference(name: name, ratio: ratio, size: size, windowSize: CGSize(width: 934, height: 525))
    }

    private func group(_ name: String, id: CGWindowID) -> VisibleWindowGroup {
        VisibleWindowGroup(ownerName: name, windows: [
            VisibleWindow(id: id, ownerName: name, title: "", pid: 1, frame: CGRect(x: 0, y: 0, width: 800, height: 600))
        ])
    }

    private func contents() throws -> String {
        try String(contentsOf: store.fileURL, encoding: .utf8)
    }

    private func write(_ text: String) throws {
        try FileManager.default.createDirectory(
            at: store.fileURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try Data(text.utf8).write(to: store.fileURL)
    }
}
