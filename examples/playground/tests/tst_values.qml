// SPDX-FileCopyrightText: 2026 Alex Indigo
// SPDX-License-Identifier: LGPL-3.0-or-later
import QtQuick
import QtTest
import GlassQml
import "../qml/Values.js" as Values

TestCase {
    name: "PlaygroundValues"

    Item { id: sample }

    function test_presetAdjustments() {
        compare(Values.presetAdjustments(20), { tintOpacity: 0.2, adaptiveMode: "Off" })
        compare(Values.presetAdjustments(78), {
            tintColor: "#a6bacd", tintOpacity: 0.78, blurRadius: 48,
            saturationLift: 0, brightnessLift: 0, edgeOpacity: 0, adaptiveMode: "Off"
        })
    }

    function test_adaptivePresets() {
        const defaults = sample.Glass.values()
        const modes = Values.adaptiveModes()
        compare(modes.map(mode => mode.value), ["Off", "Edge", "Shadow", "Vibrancy", "EdgeShadow", "DarkenFill"])
        compare(Values.adaptivePreset("Off", defaults), { adaptiveMode: "Off", adaptivePivot: 0.55 })
        for (const mode of modes.slice(1)) {
            const preset = Values.adaptivePreset(mode.value, defaults)
            compare(preset.adaptiveMode, mode.value)
            compare(preset.adaptivePivot, defaults.adaptivePivot)
            compare(preset[mode.strengthKey], defaults[mode.strengthKey])
            compare(Object.keys(preset).length, 3)
        }
        compare(Values.adaptiveMode("invalid").value, "Off")
    }

    function test_macAerialPresets() {
        compare(Values.macAerialPresets().map(preset => preset.value), ["mac", "frost-mac", "frost-mac-adaptive"])
        const shadow = { dropShadow: true, shadowRadius: 3, shadowOffsetY: 2, shadowOpacity: 0.6 }
        compare(Values.macAerialPreset("mac"), Object.assign({}, shadow, {
            frosted: false, tintOpacity: 0.6, blurRadius: 0, edgeOpacity: 0, showDate: false, adaptiveMode: "Off"
        }))
        compare(Values.macAerialPreset("frost-mac"), Object.assign({}, shadow, { adaptiveMode: "Off" }))
        compare(Values.macAerialPreset("frost-mac-adaptive"), Object.assign({}, shadow, {
            adaptiveMode: "Shadow", adaptiveShadowStrength: 1
        }))
        compare(Values.macAerialPreset("invalid"), {})
    }

    function test_serialize() {
        const material = sample.Glass.values()
        const text = { font: "Sans Serif", fontSize: 144, showDate: true }
        compare(Values.serialize(material, text, "Open water", "", true), [
            "Glass.frosted: true", 'Glass.tintColor: "#ffffff"', "Glass.tintOpacity: 0.25", "Glass.blurRadius: 8",
            "Glass.saturationLift: 0.12", "Glass.brightnessLift: 0.035", 'Glass.edgeColor: "#ffffff"',
            "Glass.edgeOpacity: 0.4", "Glass.edgeWidth: 1", "Glass.tintShade: 1", "Glass.dropShadow: false",
            "Glass.shadowRadius: 12", "Glass.shadowOffsetY: 0", "Glass.shadowOpacity: 0.6",
            "Glass.adaptiveMode: Glass.Shadow", "Glass.adaptiveEdgeStrength: 0.65", "Glass.adaptiveShadowStrength: 0.6",
            "Glass.adaptiveVibrancyStrength: 0.6", "Glass.adaptiveEdgeShadowStrength: 0.62",
            "Glass.adaptiveDarkenStrength: 0.55", "Glass.adaptivePivot: 0.55", "// Font: Sans Serif, 144 px",
            "// Date: on", "// Backdrop: Open water (moving)"
        ].join("\n"))
        material.adaptiveMode = "Off"
        text.showDate = false
        const image = Values.serialize(material, text, "Image", 'file:///a "b".png', false)
        verify(image.includes("\nGlass.adaptiveMode: Glass.Off\n"))
        verify(image.endsWith('// Date: off\n// Backdrop: Image "file:///a \\"b\\".png"'))
        verify(Values.serialize(material, { surface: true, radius: 12, compositorBlur: true }, "Stripes", "", false)
            .endsWith("\nradius: 12\n// Compositor blur preview: on\n// Backdrop: Stripes"))
    }
}
