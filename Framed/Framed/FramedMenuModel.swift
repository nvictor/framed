import AppKit
import Combine
import Foundation

@MainActor
final class FramedMenuModel: ObservableObject {
    @Published var selectedPreset: AspectRatioPreset
    @Published var selectedWidthRatio: ScreenWidthRatioPreset
    @Published var statusMessage: String
    @Published var hasAccessibilityPermission: Bool
    @Published var visibleWindowGroups: [VisibleWindowGroup]
    @Published var selectedGroupID: VisibleWindowGroup.ID?
    @Published private(set) var appPreferences: [AppPreference] = []

    private let resizer = WindowResizer()
    private let feedbackOverlay = ResizeFeedbackOverlay()
    private let userDefaults: UserDefaults
    private let preferenceStore: AppPreferenceStore
    private let selectedPresetKey = "selectedAspectRatioPreset"
    private let selectedWidthRatioKey = "selectedScreenWidthRatioPreset"
    private var resetTask: Task<Void, Never>?
    private var permissionPollTask: Task<Void, Never>?
    private var activationObserver: NSObjectProtocol?
    /// The last app the user was in before opening Framed, used to preselect
    /// its group.
    private var lastExternalAppPID: pid_t?

    static let idleStatusMessage = ""

    var selectedGroup: VisibleWindowGroup? {
        visibleWindowGroups.first { $0.id == selectedGroupID }
    }

    var displayPreview: DisplayPreview {
        let windowFrame = selectedGroup?.windows.first?.frame
        let screens = NSScreen.screens.map { (frame: $0.frame, visibleFrame: $0.visibleFrame) }
        let visibleArea = windowFrame.flatMap {
            WindowResizeMath.visibleArea(containing: $0, screens: screens)
        } ?? (NSScreen.main ?? NSScreen.screens.first).map {
            CGRect(origin: .zero, size: $0.visibleFrame.size)
        } ?? CGRect(x: 0, y: 0, width: 1600, height: 1000)

        return DisplayPreview.make(
            windowFrame: windowFrame,
            visibleArea: visibleArea,
            preset: selectedPreset,
            widthRatio: selectedWidthRatio.ratio
        )
    }

    /// The saved preference for the selected app, if any.
    var selectedPreference: AppPreference? {
        selectedGroup.flatMap(preference(for:))
    }

    /// Whether the current ratio and size are already saved for the selected app.
    var isSelectionSaved: Bool {
        guard let selectedPreference else { return false }

        return selectedPreference.ratioPreset == selectedPreset
            && selectedPreference.sizePreset == selectedWidthRatio
    }

    init(userDefaults: UserDefaults = .standard, preferenceStore: AppPreferenceStore? = nil) {
        self.userDefaults = userDefaults
        self.preferenceStore = preferenceStore ?? AppPreferenceStore()
        let initialWindows = resizer.visibleWindows()
        self.selectedPreset = .default
        self.selectedWidthRatio = .default
        self.hasAccessibilityPermission = resizer.accessibilityPermissionGranted()
        self.visibleWindowGroups = VisibleWindowGroup.groups(from: initialWindows)
        self.selectedGroupID = nil
        self.statusMessage = Self.idleStatusMessage

        logRuntimeIdentity()
        startPermissionPolling()
        startTrackingFrontmostApp()
        reloadPreferences()
        selectDefaultGroupIfNeeded()
        recallSelection()
    }

    deinit {
        if let activationObserver {
            NSWorkspace.shared.notificationCenter.removeObserver(activationObserver)
        }
        resetTask?.cancel()
        permissionPollTask?.cancel()
    }

    func selectPreset(_ preset: AspectRatioPreset) {
        selectedPreset = preset
        userDefaults.set(preset.rawValue, forKey: selectedPresetKey)
    }

    func selectWidthRatio(_ preset: ScreenWidthRatioPreset) {
        selectedWidthRatio = preset
        userDefaults.set(preset.rawValue, forKey: selectedWidthRatioKey)
    }

    func preference(for group: VisibleWindowGroup) -> AppPreference? {
        appPreferences.first { $0.name == group.ownerName }
    }

    /// Called when the popover opens. Picks up edits other tools made to the
    /// preferences file.
    func refreshOnOpen() {
        let previousPreference = selectedPreference
        reloadPreferences()
        refreshVisibleWindows()

        if selectedPreference != previousPreference {
            recallSelection()
        }
    }

    func savePreferenceForSelectedGroup() {
        guard let selectedGroup else { return }

        let preference = AppPreference(
            name: selectedGroup.ownerName,
            ratio: selectedPreset,
            size: selectedWidthRatio,
            windowSize: displayPreview.windowSize
        )

        do {
            appPreferences = try preferenceStore.save(preference)
            updateStatus(
                using: "Saved \(preference.ratio) at \(preference.sizeTitle) for \(preference.name).",
                resetOnSuccess: true
            )
        } catch {
            reportPreferencesError(error, action: "save")
        }
    }

    func forgetPreferenceForSelectedGroup() {
        guard let selectedGroup else { return }

        do {
            appPreferences = try preferenceStore.remove(name: selectedGroup.ownerName)
            updateStatus(using: "Forgot the preference for \(selectedGroup.ownerName).", resetOnSuccess: true)
        } catch {
            reportPreferencesError(error, action: "update")
        }
    }

    func showPreferencesFile() {
        NSWorkspace.shared.activateFileViewerSelecting([preferenceStore.fileURL])
    }

    func refreshVisibleWindows() {
        let windows = resizer.visibleWindows()
        visibleWindowGroups = VisibleWindowGroup.groups(from: windows)

        let previousGroupID = selectedGroupID
        if let selectedGroupID, !visibleWindowGroups.contains(where: { $0.id == selectedGroupID }) {
            self.selectedGroupID = nil
        }

        selectDefaultGroupIfNeeded()

        if selectedGroupID != previousGroupID {
            recallSelection()
        }
    }

    func selectGroup(_ group: VisibleWindowGroup) {
        guard selectedGroupID != group.id else { return }

        selectedGroupID = group.id
        recallSelection()
    }

    func applyToSelectedGroup() {
        guard let selectedGroup else { return }
        apply(to: selectedGroup)
    }

    func apply(to group: VisibleWindowGroup) {
        let outcomes = resizer.resize(
            group: group.windows,
            to: selectedPreset,
            widthRatio: selectedWidthRatio.ratio
        )
        let results = outcomes.map(\.result)
        let permissionGranted = !results.contains { $0.requiresAccessibilityPermission }

        let summary = WindowGroupResizeSummary(
            appName: group.ownerName,
            windowCount: group.windowCount,
            preset: selectedPreset,
            results: results
        )

        DispatchQueue.main.async { [weak self] in
            guard let self else { return }

            self.selectedGroupID = group.id
            self.hasAccessibilityPermission = permissionGranted && self.resizer.accessibilityPermissionGranted()
            self.updateStatus(
                using: summary.message,
                resetOnSuccess: summary.completedCount == summary.windowCount
            )
            self.feedbackOverlay.flash(outcomes.map { ($0.frame, $0.didResize) })
            self.refreshVisibleWindows()
        }
    }

    func permissionMessage() -> String {
        hasAccessibilityPermission
            ? "Accessibility access is enabled."
            : "Accessibility access is required."
    }

    /// Where System Settings lists the Accessibility permission. macOS 27
    /// renamed the pane.
    var accessibilitySettingsPath: String {
        if #available(macOS 27, *) {
            return "Privacy & Security > Device Control and Data Access"
        }

        return "Privacy & Security > Accessibility"
    }

    /// Always opens the pane, so access can be reviewed or reset even when
    /// it is already granted.
    func openAccessibilitySettings() {
        if !resizer.accessibilityPermissionGranted() {
            hasAccessibilityPermission = resizer.requestAccessibilityPermission()

            if !hasAccessibilityPermission {
                updateStatus(using: "Grant Accessibility access, then relaunch Framed.", resetOnSuccess: false)
            }
        }

        guard let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") else {
            return
        }

        NSWorkspace.shared.open(url)
    }

    private func updateStatus(using message: String, resetOnSuccess: Bool) {
        statusMessage = message
        resetTask?.cancel()

        guard resetOnSuccess else {
            return
        }

        resetTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(4))
            statusMessage = Self.idleStatusMessage
        }
    }

    /// Shows the ratio and size saved for the selected app, or the last ones
    /// picked by hand when nothing usable is saved.
    private func recallSelection() {
        if let ratio = selectedPreference?.ratioPreset, let size = selectedPreference?.sizePreset {
            selectedPreset = ratio
            selectedWidthRatio = size
            return
        }

        selectedPreset = userDefaults.string(forKey: selectedPresetKey)
            .flatMap(AspectRatioPreset.init(rawValue:)) ?? .default
        selectedWidthRatio = userDefaults.string(forKey: selectedWidthRatioKey)
            .flatMap(ScreenWidthRatioPreset.init(rawValue:)) ?? .default
    }

    private func reloadPreferences() {
        do {
            appPreferences = try preferenceStore.load()
        } catch {
            appPreferences = []
            reportPreferencesError(error, action: "read")
        }
    }

    private func reportPreferencesError(_ error: Error, action: String) {
        FramedDiagnostics.shared.log("Could not \(action) \(preferenceStore.fileURL.path): \(error)")
        updateStatus(
            using: "Could not \(action) preferences.yaml. \(error.localizedDescription)",
            resetOnSuccess: false
        )
    }

    private func selectDefaultGroupIfNeeded() {
        guard selectedGroupID == nil else { return }

        let frontmostGroup = visibleWindowGroups.first { $0.pid == lastExternalAppPID }
        selectedGroupID = (frontmostGroup ?? visibleWindowGroups.first)?.id
    }

    private func startTrackingFrontmostApp() {
        let ownPID = ProcessInfo.processInfo.processIdentifier

        if let frontmost = NSWorkspace.shared.frontmostApplication, frontmost.processIdentifier != ownPID {
            lastExternalAppPID = frontmost.processIdentifier
        }

        activationObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            guard let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
                  app.processIdentifier != ownPID
            else {
                return
            }

            let pid = app.processIdentifier
            MainActor.assumeIsolated {
                self?.lastExternalAppPID = pid
            }
        }
    }

    private func startPermissionPolling() {
        permissionPollTask = Task { @MainActor in
            while !Task.isCancelled {
                hasAccessibilityPermission = resizer.accessibilityPermissionGranted()
                try? await Task.sleep(for: .seconds(1))
            }
        }
    }

    private func logRuntimeIdentity() {
        let bundle = Bundle.main
        let bundleID = bundle.bundleIdentifier ?? "unknown"
        let bundlePath = bundle.bundleURL.path
        let executablePath = bundle.executableURL?.path ?? "unknown"
        let shortVersion = bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "unknown"
        let buildVersion = bundle.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "unknown"

        FramedDiagnostics.shared.log("Runtime identity bundleID=\(bundleID) version=\(shortVersion) build=\(buildVersion) bundlePath=\(bundlePath) executablePath=\(executablePath).")
    }
}
