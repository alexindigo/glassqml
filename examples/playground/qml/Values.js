// SPDX-FileCopyrightText: 2026 Alex Indigo
// SPDX-License-Identifier: LGPL-3.0-or-later
.pragma library

const modes = [
    { label: "Off", value: "Off" },
    { label: "Edge", value: "Edge", strengthKey: "adaptiveEdgeStrength" },
    { label: "Shadow", value: "Shadow", strengthKey: "adaptiveShadowStrength" },
    { label: "Vibrancy", value: "Vibrancy", strengthKey: "adaptiveVibrancyStrength" },
    { label: "Edge + shadow", value: "EdgeShadow", strengthKey: "adaptiveEdgeShadowStrength" },
    { label: "Darken fill", value: "DarkenFill", strengthKey: "adaptiveDarkenStrength" }
]

function adaptiveModes() {
    return modes
}

function adaptiveMode(value) {
    return modes.find(mode => mode.value === value) ?? modes[0]
}

function adaptivePreset(value, defaults) {
    const mode = adaptiveMode(value)
    const preset = { adaptiveMode: mode.value, adaptivePivot: defaults.adaptivePivot }
    if (mode.strengthKey)
        preset[mode.strengthKey] = defaults[mode.strengthKey]
    return preset
}

function presetAdjustments(preset) {
    if (preset === 78) {
        return { tintColor: "#a6bacd", tintOpacity: 0.78, blurRadius: 48,
            saturationLift: 0, brightnessLift: 0, edgeOpacity: 0, adaptiveMode: "Off" }
    }
    return { tintOpacity: preset / 100, adaptiveMode: "Off" }
}

const macPresets = [
    { label: "Mac Aerial shadow (no frost)", value: "mac" },
    { label: "Frost + Mac shadow", value: "frost-mac" },
    { label: "Frost + Mac shadow, adaptive", value: "frost-mac-adaptive" }
]

function macAerialPresets() {
    return macPresets
}

function macAerialPreset(value) {
    const shadow = { dropShadow: true, shadowRadius: 3, shadowOffsetY: 2, shadowOpacity: 0.60 }
    switch (value) {
    case "mac":
        return Object.assign(shadow, { frosted: false, tintOpacity: 0.60,
            blurRadius: 0, edgeOpacity: 0, showDate: false, adaptiveMode: "Off" })
    case "frost-mac":
        return Object.assign(shadow, { adaptiveMode: "Off" })
    case "frost-mac-adaptive":
        return Object.assign(shadow, { adaptiveMode: "Shadow", adaptiveShadowStrength: 1 })
    default:
        return {}
    }
}

function serialize(material, preview, backdrop, detail, moving) {
    const keys = ["frosted", "tintColor", "tintOpacity", "blurRadius", "saturationLift",
        "brightnessLift", "edgeColor", "edgeOpacity", "edgeWidth", "tintShade", "dropShadow",
        "shadowRadius", "shadowOffsetY", "shadowOpacity", "adaptiveMode",
        ...modes.slice(1).map(mode => mode.strengthKey), "adaptivePivot"]
    const block = keys.map(key => {
        const value = material[key]
        const literal = key === "adaptiveMode" ? "Glass." + value
            : key.endsWith("Color") ? JSON.stringify(String(value)) : value
        return "Glass." + key + ": " + literal
    })
    if (preview.surface) {
        block.push("radius: " + preview.radius,
            "// Compositor blur preview: " + (preview.compositorBlur ? "on" : "off"))
    } else {
        block.push("// Font: " + preview.font + ", " + preview.fontSize + " px",
            "// Date: " + (preview.showDate ? "on" : "off"))
    }
    block.push("// Backdrop: " + backdrop + (detail ? " " + JSON.stringify(detail) : "")
        + (moving ? " (moving)" : ""))
    return block.join("\n")
}
