# GlassQml recipes

See the [README](../README.md) for installation and minimal examples.

## A dialog over its window content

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

## A tint over compositor blur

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

## One material for a subtree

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

## Share one blur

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

## Freeze a static backdrop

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

Keep only scenery (wallpaper, video, and any intended scenery effects) in that source. Put other panels, labels, and interactive overlays alongside it, or in a `GlassSurface`'s foreground. They stay sharp and do not feed back into the blur. For an ungraded taskbar blur, set `Glass.blurRadius: 24` (or `GlassBackdrop.blurRadius: 24` when sharing), `Glass.adaptiveMode: Glass.Off`, and set `Glass.tintOpacity`, `Glass.edgeOpacity`, `Glass.saturationLift` and `Glass.brightnessLift` to zero. Put taskbar tint, highlights and controls above the blur as foreground children.

| `backdropStatus` | Meaning |
| --- | --- |
| `Glass.NoBackdrop` | No source; no backdrop pixels are sampled. |
| `Glass.Ready` | The source is in the same window and does not contain the glass. |
| `Glass.Recursive` | The source is an ancestor of the glass. |
| `Glass.OtherWindow` | The source is not attached to the glass's window. |
| `Glass.Detached` | The glass is not attached to a window. |

An unusable source renders without backdrop sampling. Qt Quick's software backend skips the shader effects; masks use their ordinary contents and rounded surfaces use the fallback tint and a simple border. An RHI backend using software OpenGL drivers still runs the shader path.

### Rotating masks with one shadow

Keep the glass item stationary so its backdrop stays aligned. To frost two independently rotating wheels with one soft shadow, give a `GlassSurface` a `maskItem` container sized by the surface. Place each wheel in its own `Item` inside the container, put the static marks and labels inside that wheel, and animate only the wheel's `rotation`. Set `layer.enabled: glass.materialActive` and `layer.smooth: true` on each wheel to cache its mask at output scale. Bind mask ink to `glass.contentColor` for fallback, and use `Text.CurveRendering` for its labels. Set `Glass.dropShadow: true` on the surface; the shadow comes from both wheels' combined alpha, so overlapping marks do not stack halos. Use `Glass.Off` for a fixed shadow or keep `Glass.Shadow` to adapt it to scenery luminance. The consumer owns wheel geometry and viewport cropping.

## Testing

In a test VM with a Wayland session and a disk-backed `TMPDIR`:

```sh
scripts/build-dev
scripts/run-tests
scripts/run-qmllint
scripts/run-clang-format-check
```

For CI or SSH without a compositor, run `scripts/with-headless-sway scripts/run-tests` instead. See [Architecture](ARCHITECTURE.md) for test coverage and dependencies.
