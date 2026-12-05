// SPDX-FileCopyrightText: 2026 Alex Indigo
// SPDX-License-Identifier: LGPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import GlassQml

Item {
    id: layer

    property Item backdrop: null
    property bool backdropLive: true
    property real backdropScale: 1
    default property alias maskData: maskHolder.data
    readonly property alias maskHolder: maskHolder
    readonly property int backdropStatus: tracker.status
    readonly property var gates: GlassLogic.gates({
        frosted: layer.Glass.frosted, status: tracker.status, sharedBackdrop: false,
        blurRadius: layer.Glass.blurRadius, edgeOpacity: layer.Glass.edgeOpacity,
        dropShadow: layer.Glass.dropShadow, shadowOpacity: layer.Glass.shadowOpacity,
        mode: layer.Glass.adaptiveMode, weights: layer.Glass.adaptiveWeights,
        shadowRadius: layer.Glass.shadowRadius, shadowOffsetY: layer.Glass.shadowOffsetY,
        softwareRenderer: layer.GraphicsInfo.api === GraphicsInfo.Software
    })
    readonly property bool materialActive: layer.gates.materialActive

    function refreshBackdrop(): void {
        sample.scheduleUpdate()
    }

    data: Item {
        id: crop
        anchors.fill: parent
        anchors.margins: -layer.gates.renderPadding

        GlassRegionTracker {
            id: tracker
            item: crop
            backdrop: layer.backdrop
            onSourceRectChanged: if (!layer.backdropLive) sample.scheduleUpdate()
        }

        ShaderEffectSource {
            id: sample
            objectName: "glassBackdropSample"
            anchors.fill: parent
            sourceItem: layer.gates.sampleBackdrop ? layer.backdrop : null
            sourceRect: layer.gates.sampleBackdrop ? tracker.sourceRect : Qt.rect(0, 0, 0, 0)
            live: layer.gates.sampleBackdrop && layer.backdropLive
            visible: false
            textureSize: GlassLogic.textureSize(Qt.size(width, height), layer.Screen.devicePixelRatio, layer.backdropScale)
        }

        component BlurPass: ShaderEffectSource {
            id: blur
            required property Item source
            required property vector2d extentUv
            required property bool active

            anchors.fill: parent
            visible: false
            // Keep the provider stable when modes change; release unused textures.
            sourceItem: active ? pass : null

            ShaderEffect {
                id: pass
                anchors.fill: parent
                property Item source: blur.source
                property vector2d extentUv: blur.extentUv
                fragmentShader: "qrc:/qt/qml/GlassQml/shaders/glass-blur.frag.qsb"
            }
        }

        BlurPass {
            id: horizontalBlur
            source: sample
            active: layer.gates.blurActive
            extentUv: Qt.vector2d(layer.Glass.blurRadius / Math.max(1, width), 0)
        }

        BlurPass {
            id: verticalBlur
            source: horizontalBlur
            active: layer.gates.blurActive
            extentUv: Qt.vector2d(0, layer.Glass.blurRadius / Math.max(1, height))
        }

        BlurPass {
            id: horizontalShadow
            source: mask
            active: layer.gates.shadowActive
            extentUv: Qt.vector2d(layer.Glass.shadowRadius / Math.max(1, width), 0)
        }

        BlurPass {
            id: verticalShadow
            source: horizontalShadow
            active: layer.gates.shadowActive
            extentUv: Qt.vector2d(0, layer.Glass.shadowRadius / Math.max(1, height))
        }

        ShaderEffect {
            objectName: "glassMaterial"
            anchors.fill: parent
            visible: layer.materialActive
            property Item source: mask
            property Item backdrop: layer.gates.blurActive ? verticalBlur : sample
            property Item shadowMask: verticalShadow
            property color tint: tracker.status === Glass.Ready ? layer.Glass.tint : layer.Glass.resolvedFallbackColor
            property real saturationLift: layer.Glass.saturationLift
            property real brightnessLift: layer.Glass.brightnessLift
            property real hasBackdrop: layer.gates.sampleBackdrop ? 1 : 0
            property vector2d edgeStep: GlassLogic.edgeSampleStep(layer.Glass.edgeWidth, crop.width, crop.height)
            property color edgeTint: layer.Glass.edgeTint
            property vector4d adaptiveWeights: layer.Glass.adaptiveWeights
            property real adaptivePivot: layer.Glass.adaptivePivot
            property real glassEnabled: layer.Glass.frosted ? 1 : 0
            property real dropShadowEnabled: layer.Glass.dropShadow ? 1 : 0
            property real dropShadowOpacity: layer.gates.dropShadowActive ? layer.Glass.shadowOpacity : 0
            property real dropShadowAdaptive: (layer.Glass.adaptiveMode === Glass.Shadow || layer.Glass.adaptiveMode === Glass.EdgeShadow) ? 1 : 0
            property vector2d shadowOffset: GlassLogic.shadowOffsetUv(layer.Glass.shadowOffsetY, crop.height)
            property vector4d backdropUvRect: Qt.vector4d(0, 0, 1, 1)
            fragmentShader: "qrc:/qt/qml/GlassQml/shaders/glass-material.frag.qsb"
        }

        ShaderEffectSource {
            id: mask
            anchors.fill: parent
            visible: false
            // Keep content live when switching between drawing it and sampling its alpha.
            hideSource: true
            sourceItem: layer.materialActive ? maskLayer : null
        }

        Item {
            id: maskLayer
            anchors.fill: parent

            Item {
                id: maskHolder
                anchors.fill: parent
                anchors.margins: layer.gates.renderPadding
            }
        }
    }
}
