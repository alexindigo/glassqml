# Architecture

1. `src/glasslogic.cpp` owns pure material conversion, capture eligibility, geometry, and render-gating functions. Qt Test exercises these without requiring a renderer.
2. `Glass` propagates per-property values via `QQuickAttachedPropertyPropagator`. `GlassRegionTracker` tracks each consumer's crop against its source, following window, ancestor, geometry, and transform changes.
3. `GlassLayer.qml` binds the render graph: source capture, mask capture, optional separable blur and shadow, and final composite. `GlassBlurPass.qml` is one axis of blur; QML does not duplicate the gating or material math.
4. Public QML types compose that graph. `GlassMask` supplies alpha, `GlassText` supplies one text item, `GlassSurface` separates the mask from foreground content, and `GlassBackdrop` shares the source-side passes. All use the same compiled blur and material shaders.
5. The QML files and compiled shaders are embedded in the backing library, which is linked into the module plugin. The installed QML import directory does not need a build tree or loose shader files.

## Origins

The original aerial-lock baseline was `705f271` (B0).

| B0 implementation | GlassQml equivalent |
| --- | --- |
| `FrostedText` clock/date layout and glyph mask | `GlassMask` for custom layouts, `GlassText` for one label |
| Tint, edge, fallback color, and adaptation weights | `Glass` and `GlassLogic` material functions |
| Padding, offset, sample step, and render gates | `GlassLogic` calculations |
| `updateSampleRect` and geometry signal wiring | `GlassRegionTracker` and `GlassLogic` coordinate helpers |
| Inline `BlurPass` | `qml/GlassBlurPass.qml` |
| `frost-blur.frag` | `shaders/glass-blur.frag`, same shader math |
| `frost-text.frag` | `shaders/glass-material.frag`, with an extra UV mapping for shared captures |
| Quickshell frost playground | Qt Quick `examples/playground/`, with `PlaygroundHost` replacing shell services |

## Tests

| CTest label | Coverage |
| --- | --- |
| `headless` | C++ logic, attached inheritance, tracker/consumer contracts, and playground helpers. Offscreen with the software Qt Quick backend. |
| `native` | End-to-end mask, text, surface, and shared backdrop pixels. Requires Wayland and an OpenGL RHI; CI can use Sway and Mesa software OpenGL. Keep DejaVu Sans installed for deterministic text fixtures. |
| `installed` | Isolated staged install, module import, and a rendered pixel check. Uses the same Wayland/RHI setup as `native`. |

Native pixel checks wait for rendered output, not performance targets. Qt warnings and skipped cases fail the CTest gates.
