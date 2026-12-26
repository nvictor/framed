# Framed

Framed is a macOS menu bar app for quickly resizing visible windows to common aspect ratios.

## Features

- Lives entirely in the menu bar.
- Lets you choose from `16:9`, `9:16`, `4:3`, `3:4`, and `1:1`.
- Sizes windows to a share of the screen width: `S` (50%), `M` (61.8%, the golden ratio), `L` (75%), or `XL` (95%).
- Saves a preferred ratio and size per app, and recalls it when you select that app. Preferences live in a [YAML file](docs/app-preferences.md) other tools can read.
- Groups visible windows by app and applies the selected ratios to every window in the chosen group.
- Uses macOS Accessibility APIs, so it needs Accessibility permission in System Settings.

Requires macOS 26.2 or later and Apple Silicon.
