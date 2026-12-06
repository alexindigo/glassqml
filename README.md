# glassqml

![A frosted 09:41 clock beside a translucent tide card over a blue and coral seascape](docs/images/hero.webp)

GlassQml is a Qt Quick module for frosted text and surfaces. Put a clock,
panel, or custom silhouette over an image, video, or live scene: the glass
blurs what is behind it while keeping its edges and controls sharp. Set the
material once for a subtree and override individual settings where needed.

- **`GlassText`** draws smooth glyph contours at output scale, even at large sizes.
- **`GlassMask`** shapes glass to the alpha of your own labels, icons, or artwork.
- **`GlassSurface`** draws rounded or custom-shaped glass beneath ordinary QML content.
- **`GlassBackdrop`** lets several items reuse one blurred capture.
- **`Glass`** provides inherited defaults, tint and rim controls, and adaptive contrast modes.

## Install

Arch Linux package: [`qt6-glassqml` (AUR)](https://aur.archlinux.org/packages/qt6-glassqml), planned for the 0.1.0 release.

From source, use Qt 6.8 or later (Qt Quick, QML, Qt Quick Controls and Shader
Tools), CMake 3.21+, Ninja, and a C++17 compiler. Tested on Qt 6.11.2 and
6.12.1 on Linux. The API is pre-1.0 and may change.

```sh
cmake -S . -B build -G Ninja -DCMAKE_BUILD_TYPE=Release
cmake --build build
sudo cmake --install build
```

If Qt does not find the installed module, add the directory containing
`GlassQml/` to `QML_IMPORT_PATH`. Set `GLASSQML_QML_INSTALL_DIR` at configure
time to choose a different QML import root.

## Usage

### Frosted text

```qml
import QtQuick
import GlassQml

Item {
    width: 480
    height: 240

    Rectangle {
        id: scenery
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0; color: "#182845" }
            GradientStop { position: 1; color: "#5aabb2" }
        }
    }

    GlassText {
        anchors.centerIn: parent
        backdrop: scenery
        text: "09:41"
        font.pixelSize: 96
    }
}
```

Replace the gradient with an `Image` or a Qt Multimedia `Video` to sample your own scene.

### A glass surface with foreground content

```qml
import QtQuick
import GlassQml

Item {
    width: 480
    height: 240

    Rectangle {
        id: scenery
        anchors.fill: parent
        color: "#325b76"
        Rectangle { anchors.centerIn: parent; width: 180; height: 180; radius: 90; color: "#b78085" }
    }

    GlassSurface {
        anchors.centerIn: parent
        width: 240
        height: 120
        backdrop: scenery
        radius: 18
        Glass.blurRadius: 24

        Text { anchors.centerIn: parent; text: "Tide table"; color: "white"; font.pixelSize: 22 }
    }
}
```

The panel blurs the scenery, not its children.

![A rounded glass card blurring the bands behind it while the tide times remain sharp](docs/images/surface.webp)

### Backdrop rules

Keep the backdrop in a separate subtree in the same window. A backdrop
cannot contain the glass; leave overlays and controls outside the capture.

See the [API reference](docs/API.md) and [recipes](docs/RECIPES.md) for
shared captures, dialogs, compositor-blurred windows, and grouped masks.

## Material defaults

Set `Glass.*` on an item or window to change its subtree. A child can
override any property independently; assign `undefined` to inherit again.
Radii, widths, and offsets are in logical pixels.

| Properties | Defaults |
| --- | --- |
| `frosted`, `blurRadius` | `true`, `8` |
| `tintColor`, `tintOpacity`, `tintShade` | white, `0.25`, `1` |
| `fallbackColor` | unset (uses the resolved tint) |
| `saturationLift`, `brightnessLift` | `0.12`, `0.035` |
| `edgeColor`, `edgeOpacity`, `edgeWidth` | white, `0.40`, `1` |
| `adaptiveMode`, `adaptivePivot` | `Glass.Shadow`, `0.55` |
| `adaptiveEdgeStrength`, `adaptiveShadowStrength` | `0.65`, `0.60` |
| `adaptiveVibrancyStrength`, `adaptiveEdgeShadowStrength`, `adaptiveDarkenStrength` | `0.60`, `0.62`, `0.55` |
| `dropShadow`, `shadowRadius`, `shadowOffsetY`, `shadowOpacity` | `false`, `12`, `0`, `0.60` |

`Glass.Shadow` adds a soft halo where the backdrop is bright. `Glass.Off`
keeps the material fixed; `Glass.Edge`, `Glass.Vibrancy`, `Glass.EdgeShadow`,
and `Glass.DarkenFill` adapt the rim, fill, or both rim and shadow.

![The same glass digits on a bright background, without adaptation on the left and with an adaptive shadow on the right](docs/images/adaptive-shadow.webp)

## Performance

- **Share a capture** with `GlassBackdrop` when several items sample the same
  scenery. It replaces per-item capture and blur; masks and shadows stay per item.
- **Keep captures small.** Nonzero blur uses two passes, and an active shadow
  uses two more. A capture scale of `0.5` uses roughly one quarter of the texels.
- **Freeze static scenery.** Set `backdropLive: false` (or `GlassBackdrop.live: false`),
  then refresh explicitly when source content changes. Geometry changes still update the crop.
- **Without a backdrop**, use the tint and rim over compositor blur. Qt Quick's
  software backend draws a fallback instead of running the glass shaders.

## Playground

Preview text and surfaces, browse backdrops, try presets, and copy the
resulting `Glass.*` settings into your QML.

```sh
scripts/build-dev
build-dev/examples/playground/glassqml-playground
```

See the [playground guide](examples/playground/README.md), [test instructions](docs/RECIPES.md#testing),
and [screenshot sources and attribution](docs/images/ATTRIBUTION.md).

## License

[LGPL-3.0-or-later](LICENSE). See the accompanying [GPL text](LICENSE-GPL).
