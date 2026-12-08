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
                    WidthChip(title: "Current", isSelected: model.selectedWidthRatio == nil) {
                        model.selectWidthRatio(nil)
                    }

                    ForEach(ScreenWidthRatioPreset.allCases) { preset in
                        WidthChip(title: preset.title, isSelected: model.selectedWidthRatio == preset) {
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
            model.refreshVisibleWindows()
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

                if !model.hasAccessibilityPermission {
                    Button("Open Accessibility Settings") {
                        model.openAccessibilitySettings()
                    }
                }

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
                        GroupRow(group: group, isSelected: model.selectedGroupID == group.id) {
                            model.selectGroup(group)
                        }
                    }
                }
            }
            .frame(maxHeight: 190)
            .scrollBounceBehavior(.basedOnSize)
        }
    }

    private var footer: some View {
        VStack(spacing: 8) {
            if !model.hasAccessibilityPermission {
                Button {
                    model.openAccessibilitySettings()
                } label: {
                    Label("Accessibility access is required", systemImage: "exclamationmark.triangle.fill")
                        .font(.callout)
                        .frame(maxWidth: .infinity)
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

            Button {
                model.applyToSelectedGroup()
            } label: {
                Text(model.selectedGroup.map { "Apply to \($0.ownerName)" } ?? "Apply")
                    .lineLimit(1)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .keyboardShortcut(.defaultAction)
            .disabled(model.selectedGroup == nil)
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
    let title: String
    let isSelected: Bool
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.callout)
                .monospacedDigit()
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
        .accessibilityLabel("Width \(title)")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

// MARK: - Display preview

private struct DisplayPreviewView: View {
    let preview: DisplayPreview
    let label: String

    private var displayAspect: CGFloat {
        guard preview.displaySize.width > 0, preview.displaySize.height > 0 else {
            return 16.0 / 10.0
        }

        return preview.displaySize.width / preview.displaySize.height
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
                .frame(height: 9)
                .background(Color.white.opacity(0.12))

                GeometryReader { proxy in
                    let fraction = preview.windowFraction
                    let width = max(8, proxy.size.width * fraction.width)
                    let height = max(8, proxy.size.height * fraction.height)

                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(Color.accentColor.opacity(0.35))
                        .overlay {
                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                .strokeBorder(Color.accentColor, lineWidth: 1.5)
                        }
                        .overlay {
                            if width >= 34, height >= 16 {
                                Text(label)
                                    .font(.caption.weight(.medium))
                                    .monospacedDigit()
                                    .foregroundStyle(.white)
                            }
                        }
                        .frame(width: width, height: height)
                        .position(x: proxy.size.width / 2, y: proxy.size.height / 2)
                        .animation(.snappy(duration: 0.25), value: preview)
                }
                .padding(4)
                .aspectRatio(displayAspect, contentMode: .fit)
            }
            .background(Color(white: 0.2))
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.15), lineWidth: 1)
            }
            .frame(maxWidth: .infinity, maxHeight: 190)

            Text("Display preview")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Display preview, \(label)")
    }
}

// MARK: - Application groups

private struct GroupRow: View {
    let group: VisibleWindowGroup
    let isSelected: Bool
    let action: () -> Void

    @State private var isHovered = false

    private var icon: NSImage? {
        group.pid.flatMap { NSRunningApplication(processIdentifier: $0)?.icon }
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
        .accessibilityLabel("\(group.ownerName), \(group.windowCountLabel)")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
