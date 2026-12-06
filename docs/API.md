# GlassQml API

Import `GlassQml` in QML. Properties below are writable unless marked read-only. Distances use logical pixels.

## `Glass` (attached)

Attach to an item or window to configure its subtree. Each setting inherits independently until overridden. Assign `undefined` to a property to resume inheritance. Reparenting updates inherited values; explicit overrides remain in effect.

| Property | Type | Default | Meaning |
| --- | --- | --- | --- |
| `frosted` | bool | `true` | Enables frost. Does not disable an independent drop shadow. |
| `tintColor` | color | `white` | Tint pigment. |
| `tintOpacity` | real | `0.25` | Tint alpha. |
| `tintShade` | real | `1` | Tint shade factor; above 1 darkens, below 1 lightens. |
| `fallbackColor` | color | unset | Overrides tint drawn without a usable backdrop. |
| `blurRadius` | int | `8` | Backdrop blur radius; zero skips blur. Shared blur uses the shared item's radius. |
| `saturationLift` | real | `0.12` | Saturation adjustment of sampled pixels. |
| `brightnessLift` | real | `0.035` | Brightness adjustment of sampled pixels. |
| `edgeColor` | color | `white` | Inner-edge pigment. |
| `edgeOpacity` | real | `0.40` | Inner-edge alpha. |
| `edgeWidth` | real | `1` | Inner-edge sample distance. |
| `adaptiveMode` | `Glass.AdaptiveMode` | `Glass.Shadow` | Selects the contrast treatment. |
| `adaptivePivot` | real | `0.55` | Luminance pivot for contrast adaptation. |
| `adaptiveEdgeStrength` | real | `0.65` | Strength for `Edge`. |
| `adaptiveShadowStrength` | real | `0.60` | Strength for `Shadow`. |
| `adaptiveVibrancyStrength` | real | `0.60` | Strength for `Vibrancy`. |
| `adaptiveEdgeShadowStrength` | real | `0.62` | Strength for `EdgeShadow`. |
| `adaptiveDarkenStrength` | real | `0.55` | Strength for `DarkenFill`. |
| `dropShadow` | bool | `false` | Enables a separate drop shadow. In `Shadow` and `EdgeShadow` modes it adapts to backdrop luminance. |
| `shadowRadius` | int | `12` | Shadow blur radius. |
| `shadowOffsetY` | int | `0` | Drop shadow offset; positive moves down. |
| `shadowOpacity` | real | `0.60` | Drop shadow alpha. |

Read-only properties:

| Property | Type | Meaning |
| --- | --- | --- |
| `tint` | color | Resolved tint, including shade and opacity. |
| `edgeTint` | color | Resolved edge pigment and opacity. |
| `adaptiveWeights` | vector4d | Resolved edge, shadow, vibrancy, and darken weights, in that order. |
| `resolvedFallbackColor` | color | `fallbackColor` if set, otherwise `tint`. |

- `Glass.values(): object` returns the current values of the writable settings, including inherited values. It returns `adaptiveMode` as its enum name, for example `"Shadow"`.
- `Glass.apply(values: object): list<string>` applies recognized settings as explicit overrides and returns unknown keys. It accepts a mode enum number or exact name; values that cannot be converted are ignored. Omitted keys are unchanged.

`Glass.AdaptiveMode`: `Off`, `Edge`, `Shadow`, `Vibrancy`, `EdgeShadow`, `DarkenFill` (see [effects](../README.md#material-defaults)).

`Glass.BackdropStatus`: `NoBackdrop` (no source), `Ready` (same window, non-recursive), `Recursive` (source contains the glass), `OtherWindow` (source window differs or is absent), `Detached` (consumer has no window). See [Backdrop rules](RECIPES.md#backdrop-rules).

## Backdrop settings common to `GlassMask`, `GlassText`, and `GlassSurface`

| Property | Type | Default | Meaning |
| --- | --- | --- | --- |
| `backdrop` | Item | `null` | Source in the same window, in a separate subtree. |
| `blurredBackdrop` | GlassBackdrop | `null` | Shared capture and blur. Takes precedence over `backdrop`. |
| `backdropLive` | bool | `true` | Tracks per-item source changes every frame when needed. Set false for a static capture. |
| `backdropScale` | real | `1` | Per-item capture scale relative to device pixel ratio. Values below 1 reduce capture resolution. |
| `backdropStatus` (read-only) | `Glass.BackdropStatus` | `Glass.NoBackdrop` | Current relationship between consumer and source. |
| `materialActive` (read-only) | bool | derived | Whether the shader material is active. |
| `contentColor` (read-only) | color | derived | White while the shader is active, otherwise `Glass.resolvedFallbackColor`. Use for mask content to match the fallback. |

`refreshBackdrop()` schedules a fresh capture, delegating to the shared backdrop when present. The shared backdrop's `live` and `textureScale` control its own capture in place of the consumer's per-item settings.

## `GlassMask`

Draws glass in the alpha shape of its default `content` (`list<QtObject>`, initially empty). Place labels, images, or shapes inside. Its implicit size follows the content bounds; the content is centered. In the software fallback content draws as-is, so bind its colors to `contentColor` when you want the fallback tint.

## `GlassText`

A `GlassMask` with one text item. It also inherits `GlassMask`'s settings. Properties forward to Qt Quick `Text`, with plain text and bold styling by default. The glyph mask uses Qt Quick's curve renderer instead of the distance-field cache. For a custom multi-line or multi-font `GlassMask`, use `renderType: Text.CurveRendering` on each `Text` run. Font weight, style, variable axes, and OpenType features use the standard `font` properties.

| Property | Type | Default | Meaning |
| --- | --- | --- | --- |
| `text` | string | empty | Text to draw. |
| `font` | font | system font, bold | Glyph style and size. |
| `horizontalAlignment` | enumeration | natural direction | Alignment within the text width. |
| `verticalAlignment` | enumeration | `Text.AlignTop` | Vertical text alignment. |
| `wrapMode` | enumeration | `Text.NoWrap` | Wrap policy. Set a width to wrap. |
| `elide` | enumeration | `Text.ElideNone` | Truncation policy. Set a width to elide. |
| `lineHeight` | real | `1.0` | Proportional factor or fixed line height. |
| `lineHeightMode` | enumeration | `Text.ProportionalHeight` | Units for `lineHeight`. |
| `maximumLineCount` | int | unlimited | Maximum visible lines. |
| `textFormat` | enumeration | `Text.PlainText` | Interpretation of the input string. |
| `contentWidth` (read-only) | real | derived | Width of laid-out text; `implicitWidth` remains its natural width. |
| `contentHeight` (read-only) | real | derived | Height of laid-out text. |

## `GlassSurface`

Draws a panel with separate foreground contents. It does not clip or mask foreground children to the panel shape.

The built-in rounded mask uses an antialiased silhouette. Its shader rim still works when blur and shadow are off; on the software backend the rounded mask uses a simple border instead.

| Property | Type | Default | Meaning |
| --- | --- | --- | --- |
| `radius` | real | `0` | Default corner radius. |
| `topLeftRadius`, `topRightRadius`, `bottomLeftRadius`, `bottomRightRadius` | real | `-1` each | Individual corner radii; negative uses `radius`. |
| `maskItem` | Item | `null` | Custom alpha mask instead of the rounded rectangle. Visually reparented and sized to the surface while in use. |
| `contentItem` (read-only) | Item | built-in | Foreground container that fills the surface. |
| `content` (default) | list<QtObject> | empty | Foreground children hosted by `contentItem`. |

## `GlassBackdrop`

Produces one source texture for multiple glass items. Keep all consumers and the source in the same window; choose a source region covering the consumers and the padding they need. It is not a visual glass panel.

| Property | Type | Default | Meaning |
| --- | --- | --- | --- |
| `source` | Item | `null` | Item to capture. |
| `region` | rect | empty | Capture area in source coordinates; empty means the full source. |
| `blurRadius` | int | `Glass.blurRadius` | Shared radius; zero skips blur passes. |
| `live` | bool | `true` | Updates when source pixels change. |
| `textureScale` | real | `1` | Capture scale relative to device pixels. |
| `effectiveRegion` (read-only) | rect | derived | Actual area captured. |
| `texture` (read-only) | Item | derived | Texture provider, raw at radius zero and blurred otherwise. |
| `captureActive` (read-only) | bool | derived | A nonempty source can be captured by the current backend. |
| `blurActive` (read-only) | bool | derived | Capture is active and the blur radius is positive. |

`refresh()` schedules an update of the shared capture.

`GlassLayer`, `GlassBlurPass`, `GlassRegionTracker`, and `GlassLogic` are internal. QML helper functions used to implement the public components are not API.
