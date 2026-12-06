# Changelog

## 0.1.0 - 2026-12-05

Initial release. Add frosted text and panels to Qt Quick with one inherited, customizable material. Share a blur between items or let each item sample its own backdrop.

- `Glass`: inheritable material settings and adaptive contrast modes.
- `GlassMask`: frosted material clipped to arbitrary QML content.
- `GlassText`: frosted text with Qt Quick text controls and smooth, output-scale glyph contours.
- `GlassSurface`: rounded or custom-mask panels with separate foreground content and crisp inner rims even at zero blur.
- `GlassBackdrop`: reusable blur with static capture and resolution controls.
- Playground: text and surface previews, backdrop browsing, presets, and QML export.
