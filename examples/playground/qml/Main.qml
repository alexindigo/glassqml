// SPDX-FileCopyrightText: 2026 Alex Indigo
// SPDX-License-Identifier: LGPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Dialogs
import QtQuick.Layouts
import GlassPlayground
import GlassQml
import "Backdrops.js" as Backdrops
import "Values.js" as Values

ApplicationWindow {
    id: window
    title: "GlassQml playground"
    visible: true
    width: 1120
    height: 700
    minimumWidth: 800
    minimumHeight: 480

    readonly property bool surfaceMode: tabs.currentIndex === 1
    readonly property var defaults: product.Glass.values()
    property var material: defaults
    property bool showDate: true
    property int clockSize: Math.round(Math.max(24, Math.min(preview.width * 0.19, 170)))
    property int radius: 16
    property bool compositorBlur: false

    function applyMaterial(values: var): void {
        preview.Glass.apply(values)
        material = preview.Glass.values()
    }

    function adjust(key: string, value: var): void {
        applyMaterial({ [key]: value })
    }

    function loadPreset(preset: var): void {
        const values = Object.assign({}, defaults, preset)
        showDate = values.showDate ?? true
        delete values.showDate
        applyMaterial(values)
    }

    function copyValues(): void {
        PlaygroundHost.copyText(Values.serialize(material, {
            surface: surfaceMode, radius, compositorBlur, showDate,
            font: clock.font.family, fontSize: clock.font.pixelSize
        }, library.current.name, String(library.current.url ?? ""), scene.playing))
    }

    Item { id: product; visible: false }
    BackdropLibrary { id: library }

    FolderDialog {
        id: folders
        title: "Choose a folder of backdrop images"
        onAccepted: library.openFolder(selectedFolder)
    }

    Shortcut {
        sequence: "Alt+Left"
        enabled: !folders.visible && !colors.visible && !adaptivePicker.popup.visible && !macPresetPicker.popup.visible
        onActivated: library.step(-1)
    }
    Shortcut {
        sequence: "Alt+Right"
        enabled: !folders.visible && !colors.visible && !adaptivePicker.popup.visible && !macPresetPicker.popup.visible
        onActivated: library.step(1)
    }
    Shortcut { sequence: "Ctrl+1"; onActivated: tabs.currentIndex = 0 }
    Shortcut { sequence: "Ctrl+2"; onActivated: tabs.currentIndex = 1 }
    Shortcut { sequence: "Ctrl+Shift+C"; onActivated: window.copyValues() }

    ColorDialog {
        id: colors
        property string setting
        title: setting === "tintColor" ? "Tint color" : "Edge color"
        function openFor(key: string, initial: color): void {
            setting = key
            selectedColor = initial
            open()
        }
        onAccepted: window.adjust(setting, selectedColor)
    }

    component Knob: RowLayout {
        id: knob
        required property string name
        required property real reading
        property alias from: slider.from
        property alias to: slider.to
        property alias step: slider.stepSize
        property int decimals: 0
        property string unit: ""
        signal adjusted(real reading)

        Layout.fillWidth: true
        Label { text: knob.name; Layout.preferredWidth: 112 }
        Slider {
            id: slider
            Layout.fillWidth: true
            value: knob.reading
            onMoved: knob.adjusted(Number(value.toFixed(knob.decimals)))
            Accessible.name: knob.name
        }
        Label {
            Layout.preferredWidth: 54
            horizontalAlignment: Text.AlignRight
            text: knob.reading.toFixed(knob.decimals) + knob.unit
        }
    }

    component SceneArrow: Button {
        id: arrow
        required property bool previous
        Accessible.name: previous ? "Previous backdrop" : "Next backdrop"
        implicitHeight: 36
        implicitWidth: implicitHeight
        padding: 0
        contentItem: Item {
            Image {
                anchors.centerIn: parent
                width: 16
                height: width
                source: "chevron.svg"
                mirror: arrow.previous
            }
        }
    }

    RowLayout {
        anchors.fill: parent
        spacing: 0

        Item {
            id: preview
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumWidth: 360
            Layout.preferredWidth: 700
            clip: true

            Backdrop { id: scene; anchors.fill: parent; entry: library.current }

            GlassMask {
                id: textGlass
                anchors.centerIn: parent
                visible: !window.surfaceMode
                backdrop: scene

                Column {
                    spacing: 6
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        visible: window.showDate
                        text: "Friday, December 4"
                        renderType: Text.CurveRendering
                        font.pixelSize: Math.max(18, Math.round(clock.font.pixelSize * 0.20))
                        color: textGlass.contentColor
                    }
                    Text {
                        id: clock
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "09:41"
                        renderType: Text.CurveRendering
                        font.pixelSize: window.clockSize
                        font.weight: Font.DemiBold
                        color: textGlass.contentColor
                    }
                }
            }

            GlassSurface {
                id: panel
                anchors.centerIn: parent
                visible: window.surfaceMode
                width: 360
                height: 220
                radius: window.radius
                backdrop: window.compositorBlur ? null : scene

                Column {
                    anchors.centerIn: parent
                    spacing: 10
                    Label {
                        text: "Glass surface"
                        font.pixelSize: 24
                        font.bold: true
                        color: "white"
                        style: Text.Outline
                        styleColor: "#a0202530"
                    }
                    Label {
                        text: "Rounded corners and readable content.\nTune the material over the same backdrop."
                        color: "white"
                        style: Text.Outline
                        styleColor: "#a0202530"
                    }
                }
            }

            Label {
                anchors.bottom: parent.bottom
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottomMargin: 16
                color: "white"
                width: parent.width * 0.9
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                visible: text.length > 0
                text: scene.error
            }
        }

        ColumnLayout {
            Layout.fillWidth: false
            Layout.preferredWidth: 390
            Layout.fillHeight: true
            Layout.margins: 14
            spacing: 8

            TabBar {
                id: tabs
                Layout.fillWidth: true
                TabButton { text: "Text" }
                TabButton { text: "Surface" }
            }

            RowLayout {
                Layout.fillWidth: true
                SceneArrow { previous: true; onClicked: library.step(-1) }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    Label {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        font.bold: true
                        text: library.current.name
                    }
                    Label {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        font.pixelSize: 12
                        text: Backdrops.summary(library.currentIndex, library.entries.length, scene.luminance, scene.error)
                    }
                }
                SceneArrow { previous: false; onClicked: library.step(1) }
                Button { text: "Folder..."; onClicked: folders.open() }
                Button {
                    text: scene.playing ? "Pause" : "Play"
                    visible: scene.isVideo
                    enabled: scene.canPlay
                    onClicked: scene.togglePlayback()
                }
            }

            ScrollView {
                id: scroll
                Layout.fillHeight: true
                Layout.fillWidth: true
                contentWidth: availableWidth - 12
                contentHeight: materialControls.height
                clip: true

                ColumnLayout {
                    id: materialControls
                    width: scroll.contentWidth
                    spacing: 6

                    RowLayout {
                        Layout.fillWidth: true
                        visible: !window.surfaceMode
                        Switch {
                            text: checked ? "Date: on" : "Date: off"
                            checked: window.showDate
                            onToggled: window.showDate = checked
                        }
                        Knob {
                            name: "Clock size"
                            reading: window.clockSize
                            from: 24; to: 240; step: 1; unit: " px"
                            onAdjusted: reading => window.clockSize = reading
                        }
                    }
                    Switch {
                        visible: window.surfaceMode
                        text: checked ? "Compositor blur: on" : "Compositor blur: off"
                        checked: window.compositorBlur
                        onToggled: window.compositorBlur = checked
                    }
                    Knob {
                        visible: window.surfaceMode
                        name: "Radius"
                        reading: window.radius
                        from: 0; to: 48; step: 1; unit: " px"
                        onAdjusted: reading => window.radius = reading
                    }

                    Label { text: "Material"; font.bold: true; Layout.topMargin: 4 }
                    RowLayout {
                        Layout.fillWidth: true
                        Switch {
                            text: checked ? "Frost: on" : "Frost: off"
                            checked: window.material.frosted
                            onToggled: window.adjust("frosted", checked)
                        }
                        Switch {
                            text: checked ? "Drop shadow: on" : "Drop shadow: off"
                            checked: window.material.dropShadow
                            onToggled: window.adjust("dropShadow", checked)
                        }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        Button {
                            Layout.fillWidth: true
                            text: "Tint " + window.material.tintColor
                            onClicked: colors.openFor("tintColor", window.material.tintColor)
                        }
                        Button {
                            Layout.fillWidth: true
                            text: "Edge " + window.material.edgeColor
                            onClicked: colors.openFor("edgeColor", window.material.edgeColor)
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Label { text: "Adaptive mode"; Layout.preferredWidth: 112 }
                        ComboBox {
                            id: adaptivePicker
                            Layout.fillWidth: true
                            Accessible.name: "Adaptive mode"
                            textRole: "label"
                            valueRole: "value"
                            model: Values.adaptiveModes()
                            currentValue: window.material.adaptiveMode
                            onActivated: window.adjust("adaptiveMode", currentValue)
                        }
                        Button {
                            text: "Use preset"
                            enabled: window.material.adaptiveMode !== "Off"
                            onClicked: window.applyMaterial(Values.adaptivePreset(window.material.adaptiveMode, window.defaults))
                        }
                    }
                    Knob {
                        id: strength
                        readonly property string key: Values.adaptiveMode(window.material.adaptiveMode).strengthKey ?? ""
                        name: "Strength"
                        reading: key ? window.material[key] * 100 : 0
                        enabled: key !== ""
                        from: 0; to: 100; step: 1; unit: "%"
                        onAdjusted: reading => window.adjust(strength.key, reading / 100)
                    }
                    Knob {
                        name: "Luma pivot"
                        reading: window.material.adaptivePivot * 100
                        enabled: strength.enabled
                        from: 0; to: 100; step: 1; unit: "%"
                        onAdjusted: reading => window.adjust("adaptivePivot", reading / 100)
                    }
                    Repeater {
                        model: [
                            { key: "tintOpacity", label: "Tint alpha", min: 0, max: 100, step: 1, scale: 100, digits: 0, unit: "%" },
                            { key: "blurRadius", label: "Blur radius", min: 0, max: 64, step: 1, scale: 1, digits: 0, unit: " px" },
                            { key: "saturationLift", label: "Saturation lift", min: -100, max: 100, step: 1, scale: 100, digits: 0, unit: "%" },
                            { key: "brightnessLift", label: "Brightness lift", min: -25, max: 25, step: 0.5, scale: 100, digits: 1, unit: "%" },
                            { key: "edgeOpacity", label: "Edge alpha", min: 0, max: 100, step: 1, scale: 100, digits: 0, unit: "%" },
                            { key: "edgeWidth", label: "Edge width", min: 0, max: 6, step: 0.25, scale: 1, digits: 2, unit: " px" },
                            { key: "tintShade", label: "Tint shade", min: 0.5, max: 2.5, step: 0.05, scale: 1, digits: 2, unit: "x" },
                            { key: "shadowRadius", label: "Shadow radius", min: 0, max: 32, step: 1, scale: 1, digits: 0, unit: " px" },
                            { key: "shadowOffsetY", label: "Shadow Y offset", min: -16, max: 16, step: 1, scale: 1, digits: 0, unit: " px" },
                            { key: "shadowOpacity", label: "Shadow alpha", min: 0, max: 100, step: 1, scale: 100, digits: 0, unit: "%" }
                        ]
                        delegate: Knob {
                            id: control
                            required property var modelData
                            name: modelData.label
                            reading: window.material[modelData.key] * modelData.scale
                            from: modelData.min
                            to: modelData.max
                            step: modelData.step
                            decimals: modelData.digits
                            unit: modelData.unit
                            onAdjusted: reading => window.adjust(control.modelData.key, reading / control.modelData.scale)
                        }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Repeater {
                    model: [10, 20, 30, 78]
                    Button {
                        required property int modelData
                        Layout.fillWidth: true
                        text: modelData === 78 ? "78% (old)" : modelData + "%"
                        onClicked: window.loadPreset(Values.presetAdjustments(modelData))
                    }
                }
            }
            ComboBox {
                id: macPresetPicker
                Layout.fillWidth: true
                Accessible.name: "Mac Aerial shadow presets"
                displayText: "Load Mac Aerial shadow preset..."
                currentIndex: -1
                textRole: "label"
                valueRole: "value"
                model: Values.macAerialPresets()
                onActivated: {
                    window.loadPreset(Values.macAerialPreset(currentValue))
                    currentIndex = -1
                }
            }
            RowLayout {
                Layout.fillWidth: true
                Button { text: "Reset to defaults"; Layout.fillWidth: true; onClicked: window.loadPreset({}) }
                Button { text: "Copy values"; Layout.fillWidth: true; onClicked: window.copyValues() }
            }
        }
    }
}
