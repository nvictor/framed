# App preferences format

Framed stores one preferred ratio and size per app in a YAML file that other tools can read and write.

## Location

```
~/Library/Application Support/Framed/preferences.yaml
```

- The file is created the first time you save a preference.
- To export it, copy the file. In Framed, choose Options > Show Preferences File.

## Example

```yaml
version: 1
apps:
- name: Safari
  ratio: '16:9'
  size: 61.8%
  width: 934
  height: 525
```

## Fields

| Field | Type | Required | Meaning |
| --- | --- | --- | --- |
| `version` | integer | yes | Format version. Currently `1`. |
| `apps` | list | yes | One entry per app. May be empty. |
| `name` | string | yes | App name as macOS reports it for the app's windows (`kCGWindowOwnerName`). Unique and case-sensitive. |
| `ratio` | string | yes | Width to height. Framed supports `16:9`, `9:16`, `4:3`, `3:4`, and `1:1`. |
| `size` | string | yes | Window width as a share of the display's usable width. Framed supports `50%`, `61.8%`, `75%`, and `95%`, shown in the app as S, M, L, and XL. |
| `width` | integer | no | Window width in points when the preference was saved. |
| `height` | integer | no | Window height in points when the preference was saved. |

## Reading the file

- `ratio` and `size` are the preference. Framed resolves them again on whichever display the window is on.
- `width` and `height` are a snapshot for tools that need absolute numbers. They are only exact on a display with the same usable area as the one in use when the preference was saved.
- Points are not pixels. Multiply by the display's backing scale factor (2 on most Retina displays) to get pixels.
- The usable area excludes the menu bar and the Dock (`NSScreen.visibleFrame`).

To resolve `ratio` and `size` on a display:

1. `width = usable width * size`
2. `height = width * ratio height / ratio width`
3. If `height` is larger than the usable height, set `height` to the usable height and derive `width` from the ratio.

## Writing the file

- Quote `ratio`. YAML 1.1 parsers read an unquoted `16:9` as the number 969.
- Write the file atomically. Framed rereads it when its popover opens and before each save.
- Framed keeps entries whose `ratio` or `size` it does not support, but does not recall them.
- Framed drops comments and unknown fields when it saves.
- Framed does not modify a file it cannot parse, or one with another `version`.
