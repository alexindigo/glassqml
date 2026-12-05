# glassqml

GlassQml draws frosted text, masks, and panels over a Qt Quick backdrop. It shares material settings across a QML subtree and can reuse one blurred capture across several items.

## Install

Requires Qt 6.8 or later (Core, Gui, Qml, Quick, Quick Controls, and Shader Tools), CMake 3.21+, and a C++17 compiler. The verification lanes use Qt 6.11.2 and 6.12.1. The API is pre-release and may change.

```sh
cmake -S . -B build -G Ninja
cmake --build build
sudo cmake --install build
```

Add the installed QML root (the directory containing `GlassQml/`) to the engine's import paths if Qt does not already search it. Set `GLASSQML_QML_INSTALL_DIR` at configure time to change the destination. The planned AUR package is `qt6-glassqml` once released.

## Usage

### Frosted text over video

```qml
import QtQuick
import QtMultimedia
import GlassQml

Item {
    width: 640
    height: 360

    Video {
        id: video
        anchors.fill: parent
        source: "file:///path/to/background.mp4"
        autoPlay: true
    }
    GlassText {
        anchors.centerIn: parent
        backdrop: video
        text: "09:41"
        font.pixelSize: 96
    }
}
```

Qt Multimedia is only required by this video example, not by GlassQml.
Use `GlassMask` instead of `GlassText` for a custom group of glyphs or non-text shapes.

### A dialog over its window content

```qml
import QtQuick
import QtQuick.Controls
import GlassQml

ApplicationWindow {
    id: window
    width: 640
    height: 360
    visible: true

    Button { anchors.centerIn: parent; text: "Open"; onClicked: dialog.open() }
    Dialog {
        id: dialog
        anchors.centerIn: Overlay.overlay
        modal: true
        popupType: Popup.Item
        background: GlassSurface { backdrop: window.contentItem; radius: 12 }
        contentItem: Label { text: "A frosted dialog"; padding: 24 }
    }
}
```

An item-based popup lives in the overlay, outside `window.contentItem` but in the same window. Do not use a separate popup window for this setup.

### A tint over compositor blur

```qml
import QtQuick
import QtQuick.Window
import GlassQml

Window {
    visible: true
    width: 360
    height: 160
    color: "transparent"

    GlassSurface {
        anchors.fill: parent
        radius: 12
        Glass.tintColor: "#1e293b"
        Glass.tintOpacity: 0.8
    }
}
```

Configure window blur in the compositor. With no `backdrop` the module tints the surface without capturing the desktop.

### One material for a subtree

```qml
import QtQuick
import GlassQml

Item {
    Glass.tintOpacity: 0.35
    Glass.adaptiveMode: Glass.EdgeShadow

    GlassText { text: "Inherits both settings" }
    GlassText { y: 30; text: "Overrides the tint only"; Glass.tintOpacity: 0.60 }
}
```

### Share one blur

```qml
import QtQuick
import GlassQml

Item {
    width: 640
    height: 360
    Rectangle { id: scenery; anchors.fill: parent; color: "steelblue" }
    GlassBackdrop { id: shared; source: scenery; blurRadius: 18; textureScale: 0.5 }
    GlassText { x: 24; y: 24; blurredBackdrop: shared; text: "Morning" }
    GlassSurface { x: 24; y: 56; width: 220; height: 80; blurredBackdrop: shared; radius: 12 }
}
```

### Freeze a static backdrop

```qml
import QtQuick
import GlassQml

Item {
    width: 640
    height: 360
    Rectangle { id: artwork; anchors.fill: parent; color: "steelblue" }
    GlassText {
        id: heading
        anchors.centerIn: parent
        backdrop: artwork
        backdropLive: false
        text: "Static capture"
        font.pixelSize: 52
    }
    TapHandler {
        onTapped: {
            artwork.color = "teal"
            heading.refreshBackdrop()
        }
    }
}
```

For asynchronous content, refresh once it is ready. For shared captures use `GlassBackdrop.live: false` and `refresh()` on the shared item.

## Backdrop rules

Put the backdrop in a sibling item behind the glass, or in another branch of the same window. The captured subtree must not contain the glass; capturing its own parent or the whole scene can create recursion.

| `backdropStatus` | Meaning |
| --- | --- |
| `Glass.NoBackdrop` | No source; no backdrop pixels are sampled. |
| `Glass.Ready` | The source is in the same window and does not contain the glass. |
| `Glass.Recursive` | The source is an ancestor of the glass. |
| `Glass.OtherWindow` | The source is not attached to the glass's window. |
| `Glass.Detached` | The glass is not attached to a window. |

An unusable source renders without backdrop sampling. Qt Quick's software backend skips the shader effects; masks use their ordinary contents and surfaces use the fallback tint. An RHI backend using software OpenGL drivers still runs the shader path.

## Material defaults

| Properties | Defaults |
| --- | --- |
| `frosted`, `blurRadius` | `true`, `8` |
| `tintColor`, `tintOpacity`, `tintShade` | white, `0.25`, `1` |
| `fallbackColor` | unset (uses the resolved tint) |
| `saturationLift`, `brightnessLift` | `0.12`, `0.035` |
| `edgeColor`, `edgeOpacity`, `edgeWidth` | white, `0.4`, `1` |
| `adaptiveMode`, `adaptivePivot` | `Glass.Shadow`, `0.55` |
| `adaptiveEdgeStrength`, `adaptiveShadowStrength` | `0.65`, `0.60` |
| `adaptiveVibrancyStrength`, `adaptiveEdgeShadowStrength`, `adaptiveDarkenStrength` | `0.60`, `0.62`, `0.55` |
| `dropShadow`, `shadowRadius`, `shadowOffsetY`, `shadowOpacity` | `false`, `12`, `0`, `0.60` |

| Adaptive mode | Effect |
| --- | --- |
| `Off` | Fixed material |
| `Edge` | Adjusts the inner outline for backdrop luminance |
| `Shadow` | Adds a directional shadow on bright backgrounds |
| `Vibrancy` | Changes the fill brightness for contrast |
| `EdgeShadow` | Combines the outline and directional shadow |
| `DarkenFill` | Darkens the fill on bright backgrounds |

See the [API reference](docs/API.md) for types and methods, and the [playground](examples/playground/README.md) to try settings on text and surfaces.

## Performance and tests

A glass item captures its padded source area and uses two blur passes for nonzero blur and two shadow passes when needed. Sharing a `GlassBackdrop` replaces per-item backdrop capture and blur with one capture and two blur passes for the shared region. Consumers still mask and composite separately and may render their own shadows. Keep capture regions small: a `backdropScale` or shared `textureScale` of `0.5` uses roughly one quarter the capture texels. A static capture does not update for source content changes until refreshed; geometry and source changes trigger a new capture.

In a test VM with a Wayland session and a disk-backed `TMPDIR`:

```sh
scripts/build-dev
scripts/run-tests
scripts/run-qmllint
scripts/run-clang-format-check
```

For CI or SSH without a compositor, run `scripts/with-headless-sway scripts/run-tests` instead. See [Architecture](docs/ARCHITECTURE.md) for test coverage and dependencies.

## License

[LGPL-3.0-or-later](LICENSE). See also the [GPL text](LICENSE-GPL) referenced by the LGPL.
