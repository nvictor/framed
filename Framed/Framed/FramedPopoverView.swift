import AppKit
import SwiftUI

struct FramedPopoverView: View {
    @ObservedObject var model: FramedMenuModel
    @ObservedObject var updater: AppUpdater

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            header

            section("Aspect Ratio") {
                HStack(spacing: 6) {
                    ForEach(AspectRatioPreset.allCases) { preset in
                        AspectRatioTile(
                            preset: preset,
                            isSelected: model.selectedPreset == preset
                        ) {
                            model.selectPreset(preset)
                        }
                    }
                }
            }

            section("Window Width") {
                HStack(spacing: 6) {
                    ForEach(ScreenWidthRatioPreset.allCases) { preset in
                        WidthChip(preset: preset, isSelected: model.selectedWidthRatio == preset) {
                            model.selectWidthRatio(preset)
                        }
                    }
                }
            }

            DisplayPreviewView(preview: model.displayPreview, label: model.selectedPreset.title)

            section("Apply To") {
                groupList
            }

            footer
        }
        .padding(16)
        .frame(width: 320)
        .onAppear {
            model.refreshOnOpen()
        }
    }

    private var header: some View {
        HStack(spacing: 8) {
            Image(systemName: "aspectratio")
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(.secondary)

            Text("Framed")
                .font(.headline)

            Spacer()

            Menu {
                Button("Refresh Windows") {
                    model.refreshVisibleWindows()
                }

                Button("Accessibility Settings...") {
                    model.openAccessibilitySettings()
                }

                Divider()

                Button("Show Preferences File") {
                    model.showPreferencesFile()
                }
                .disabled(model.appPreferences.isEmpty)

                Button(model.selectedGroup.map { "Forget Preference for \($0.ownerName)" } ?? "Forget Preference") {
                    model.forgetPreferenceForSelectedGroup()
                }
                .disabled(model.selectedPreference == nil)

                Divider()

                Button("Check for Updates...") {
                    updater.checkForUpdates()
                }
                .disabled(!updater.canCheckForUpdates)

                Button("Quit Framed") {
                    NSApplication.shared.terminate(nil)
                }
            } label: {
                Image(systemName: "gearshape")
                    .foregroundStyle(.secondary)
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
            .accessibilityLabel("Options")
        }
    }

    @ViewBuilder
    private var groupList: some View {
        if model.visibleWindowGroups.isEmpty {
            Text("No visible windows found.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 6)
        } else {
            ScrollView {
                VStack(spacing: 2) {
                    ForEach(model.visibleWindowGroups) { group in
                        GroupRow(
                            group: group,
                            preference: model.preference(for: group),
                            isSelected: model.selectedGroupID == group.id
                        ) {
                            model.selectGroup(group)
                        }
                    }
                }
            }
            // A scroll view has no height of its own, so set one: the popover
            // window must not squeeze it.
            .frame(height: min(CGFloat(model.visibleWindowGroups.count) * 34 - 2, 168))
            .scrollBounceBehavior(.basedOnSize)
        }
    }

    private var footer: some View {
        VStack(spacing: 8) {
            if !model.hasAccessibilityPermission {
                Button {
                    model.openAccessibilitySettings()
                } label: {
                    VStack(spacing: 2) {
                        Label("Accessibility access is required", systemImage: "exclamationmark.triangle.fill")
                            .font(.callout)
                        Text(model.accessibilitySettingsPath)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .foregroundStyle(.orange)
            }

            if !model.statusMessage.isEmpty {
                Text(model.statusMessage)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity)
            }

            HStack(spacing: 8) {
                Button(model.isSelectionSaved ? "Saved" : "Save") {
                    model.savePreferenceForSelectedGroup()
                }
                .buttonStyle(.bordered)
                .disabled(model.selectedGroup == nil || model.isSelectionSaved)
                .help("Remember this ratio and size for the selected app")

                Button {
                    model.applyToSelectedGroup()
                } label: {
                    Text(model.selectedGroup.map { "Apply to \($0.ownerName)" } ?? "Apply")
                        .lineLimit(1)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
                .disabled(model.selectedGroup == nil)
            }
            .controlSize(.large)
        }
    }

    private func section<Content: View>(
        _ title: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title.uppercased())
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
                .kerning(0.4)

            content()
        }
    }
}

// MARK: - Aspect ratio

private struct AspectRatioTile: View {
    let preset: AspectRatioPreset
    let isSelected: Bool
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                RoundedRectangle(cornerRadius: 3, style: .continuous)
                    .fill(isSelected ? Color.accentColor.opacity(0.85) : Color.clear)
                    .overlay {
                        RoundedRectangle(cornerRadius: 3, style: .continuous)
                            .strokeBorder(
                                isSelected ? Color.accentColor : Color.secondary.opacity(0.6),
                                lineWidth: 1.5
                            )
                    }
                    .aspectRatio(preset.widthComponent / preset.heightComponent, contentMode: .fit)
                    .frame(width: 36, height: 32)

                Text(preset.title)
                    .font(.caption)
                    .monospacedDigit()
                    .foregroundStyle(isSelected ? .primary : .secondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(Color.primary.opacity(isSelected ? 0.08 : (isHovered ? 0.05 : 0)))
            )
            .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .accessibilityLabel("Aspect ratio \(preset.title)")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

// MARK: - Width

private struct WidthChip: View {
    let preset: ScreenWidthRatioPreset
    let isSelected: Bool
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Text(preset.title)
                .font(.callout)
                .foregroundStyle(isSelected ? Color.white : Color.primary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 5)
                .background(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(
                            isSelected
                                ? AnyShapeStyle(Color.accentColor)
                                : AnyShapeStyle(Color.primary.opacity(isHovered ? 0.1 : 0.06))
                        )
                )
                .contentShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .help(preset.detail)
        .accessibilityLabel("Width \(preset.title), \(preset.detail)")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

// MARK: - Display preview

private struct DisplayPreviewView: View {
    let preview: DisplayPreview
    let label: String

    // Explicit sizes: the menu bar window does not reliably give flexible
    // views any height.
    private static let maxScreenSize = CGSize(width: 288, height: 160)
    private static let menuBarHeight: CGFloat = 9
    private static let inset: CGFloat = 4

    private var screenSize: CGSize {
        let display = preview.displaySize
        let aspect = display.width > 0 && display.height > 0 ? display.width / display.height : 16.0 / 10.0
        let width = min(Self.maxScreenSize.width, Self.maxScreenSize.height * aspect)

        return CGSize(width: width, height: width / aspect)
    }

    private var windowSize: CGSize {
        let fraction = preview.windowFraction

        return CGSize(
            width: max(8, (screenSize.width - Self.inset * 2) * fraction.width),
            height: max(8, (screenSize.height - Self.inset * 2) * fraction.height)
        )
    }

    var body: some View {
        VStack(spacing: 6) {
            VStack(spacing: 0) {
                HStack(spacing: 3) {
                    ForEach(0..<3, id: \.self) { _ in
                        Circle()
                            .fill(Color.white.opacity(0.35))
                            .frame(width: 3, height: 3)
                    }
                    Spacer()
                }
                .padding(.horizontal, 6)
                .frame(height: Self.menuBarHeight)
                .background(Color.white.opacity(0.12))

                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .fill(Color.accentColor.opacity(0.35))
                    .overlay {
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .strokeBorder(Color.accentColor, lineWidth: 1.5)
                    }
                    .overlay {
                        if windowSize.width >= 34, windowSize.height >= 16 {
                            Text(label)
                                .font(.caption.weight(.medium))
                                .monospacedDigit()
                                .foregroundStyle(.white)
                        }
                    }
                    .frame(width: windowSize.width, height: windowSize.height)
                    .frame(width: screenSize.width, height: screenSize.height)
                    .animation(.snappy(duration: 0.25), value: preview)
            }
            .frame(width: screenSize.width)
            .background(Color(white: 0.2))
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.15), lineWidth: 1)
            }

            Text("Display preview")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Display preview, \(label)")
    }
}

// MARK: - Application groups

private struct GroupRow: View {
    let group: VisibleWindowGroup
    let preference: AppPreference?
    let isSelected: Bool
    let action: () -> Void

    @State private var isHovered = false

    private var icon: NSImage? {
        group.pid.flatMap { NSRunningApplication(processIdentifier: $0)?.icon }
    }

    private var preferenceLabel: String? {
        preference.map { "Saved: \($0.ratio) at \($0.sizeTitle)" }
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Group {
                    if let icon {
                        Image(nsImage: icon)
                            .resizable()
                            .interpolation(.high)
                    } else {
                        Image(systemName: "macwindow")
                            .resizable()
                            .scaledToFit()
                            .foregroundStyle(.secondary)
                            .padding(3)
                    }
                }
                .frame(width: 22, height: 22)

                Text(group.ownerName)
                    .lineLimit(1)
                    .truncationMode(.tail)

                if let preferenceLabel {
                    Image(systemName: "bookmark.fill")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .help(preferenceLabel)
                }

                Spacer(minLength: 8)

                Text(group.windowCountLabel)
                    .font(.callout)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .fixedSize()

                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(isSelected ? AnyShapeStyle(Color.accentColor) : AnyShapeStyle(.tertiary))
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .background(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(Color.primary.opacity(isSelected ? 0.08 : (isHovered ? 0.05 : 0)))
            )
            .contentShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .accessibilityLabel([group.ownerName, group.windowCountLabel, preferenceLabel].compactMap { $0 }.joined(separator: ", "))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
