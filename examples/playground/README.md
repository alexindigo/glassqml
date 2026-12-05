# GlassQml playground

Build and run the example from the repository root:

```sh
scripts/build-dev
build-dev/examples/playground/glassqml-playground [--backdrop-dir DIR ...]
```

Use **Text** to preview a `GlassMask` clock in the system font and **Surface**
to tune a `GlassSurface`. The material controls and presets apply to both.
**Compositor blur** disconnects the item's backdrop to demonstrate tint-only
mode; it does not enable window blur on your compositor. **Copy values**
(`Ctrl+Shift+C`) sends the QML settings to the clipboard and stdout.
`Ctrl+1` and `Ctrl+2` switch preview modes.

Use the arrows (`Alt+Left` and `Alt+Right`) to cycle through built-in scenes (including a striped test
pattern), wallpapers, and cached Aerial videos. Images are discovered under
`~/Documents/wallpapers` and `~/Documents/atmosphera/wallpapers`; repeat
`--backdrop-dir` to replace those directories, or use **Folder...** to browse
another directory during a run. Video playback needs Qt Multimedia and an
appropriate decoder, but the example builds and runs without it. It reads the
existing Aerial cache and does not fetch or modify it.

| Adaptive mode | Effect |
| --- | --- |
| `Off` | Fixed material |
| `Edge` | Changes the outline with backdrop luminance |
| `Shadow` | Adds a directional shadow on bright backgrounds |
| `Vibrancy` | Changes the brightness of the fill for contrast |
| `EdgeShadow` | Combines edge and directional shadow |
| `DarkenFill` | Darkens the fill on bright backgrounds |

The 10%, 20%, 30%, and legacy 78% presets change the tint. The Mac Aerial
presets offer the short clock shadow with no frost, fixed frost, or adaptive
frost. They do not reproduce the Macintosh theme's font.
