import Foundation
import Yams

/// Reads and writes the YAML file of app preferences.
///
/// Every change re-reads the file first, so edits made by hand or by other
/// tools survive, and a file that cannot be read is never overwritten.
struct AppPreferenceStore {
    enum StoreError: LocalizedError {
        case unsupportedVersion(Int)

        var errorDescription: String? {
            switch self {
            case .unsupportedVersion(let version):
                return "Unsupported preferences version \(version)."
            }
        }
    }

    private struct Document: Codable {
        var version: Int
        var apps: [AppPreference]
    }

    static let currentVersion = 1

    static var defaultFileURL: URL {
        URL.applicationSupportDirectory.appending(path: "Framed/preferences.yaml")
    }

    let fileURL: URL

    init(fileURL: URL = AppPreferenceStore.defaultFileURL) {
        self.fileURL = fileURL
    }

    func load() throws -> [AppPreference] {
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            return []
        }

        let document = try YAMLDecoder().decode(Document.self, from: Data(contentsOf: fileURL))
        guard document.version == Self.currentVersion else {
            throw StoreError.unsupportedVersion(document.version)
        }

        return document.apps
    }

    /// Adds `preference`, replacing any saved for the same app, and returns
    /// the updated list.
    func save(_ preference: AppPreference) throws -> [AppPreference] {
        var apps = try load().filter { $0.name != preference.name }
        apps.append(preference)
        return try write(apps)
    }

    func remove(name: String) throws -> [AppPreference] {
        try write(load().filter { $0.name != name })
    }

    private func write(_ apps: [AppPreference]) throws -> [AppPreference] {
        let sorted = apps.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        let encoder = YAMLEncoder()
        encoder.options.allowUnicode = true
        let yaml = try encoder.encode(Document(version: Self.currentVersion, apps: sorted))

        try FileManager.default.createDirectory(
            at: fileURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try Data(yaml.utf8).write(to: fileURL, options: .atomic)
        return sorted
    }
}
