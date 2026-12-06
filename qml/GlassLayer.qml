// SPDX-FileCopyrightText: 2026 Alex Indigo
// SPDX-License-Identifier: LGPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import GlassQml

Item {
    id: renderGraph

    property Item backdrop: null
    property GlassBackdrop blurredBackdrop: null
    property bool backdropLive: true
    property real backdropScale: 1
    default property alias maskData: maskHolder.data
    readonly property alias maskHolder: maskHolder
    readonly property Item sourceItem: renderGraph.blurredBackdrop ? renderGraph.blurredBackdrop.source : renderGraph.backdrop
    readonly property int backdropStatus: tracker.status
    readonly property var gates: GlassLogic.gates({
        frosted: renderGraph.Glass.frosted, status: tracker.status, sharedBackdrop: renderGraph.blurredBackdrop !== null,
        blurRadius: renderGraph.Glass.blurRadius, edgeOpacity: renderGraph.Glass.edgeOpacity,
        edgeWidth: renderGraph.Glass.edgeWidth,
        dropShadow: renderGraph.Glass.dropShadow, shadowOpacity: renderGraph.Glass.shadowOpacity,
        mode: renderGraph.Glass.adaptiveMode, weights: renderGraph.Glass.adaptiveWeights,
        shadowRadius: renderGraph.Glass.shadowRadius, shadowOffsetY: renderGraph.Glass.shadowOffsetY,
        softwareRenderer: renderGraph.GraphicsInfo.api === GraphicsInfo.Software
    })
    readonly property bool materialActive: renderGraph.gates.materialActive

    function refreshBackdrop(): void {
        if (renderGraph.blurredBackdrop)
            renderGraph.blurredBackdrop.refresh()
        else
            sample.scheduleUpdate()
    }

    data: Item {
        id: crop
        anchors.fill: parent
        anchors.margins: -renderGraph.gates.renderPadding

        GlassRegionTracker {
            id: tracker
            item: crop
            backdrop: renderGraph.sourceItem
            region: renderGraph.blurredBackdrop ? renderGraph.blurredBackdrop.effectiveRegion : Qt.rect(0, 0, 0, 0)
        }

        ShaderEffectSource {
            id: sample
            objectName: "glassBackdropSample"
            anchors.fill: parent
            sourceItem: renderGraph.gates.sampleBackdrop ? renderGraph.backdrop : null
            sourceRect: renderGraph.gates.sampleBackdrop ? tracker.sourceRect : Qt.rect(0, 0, 0, 0)
            live: renderGraph.gates.sampleBackdrop && renderGraph.backdropLive
            visible: false
            textureSize: GlassLogic.textureSize(Qt.size(width, height), renderGraph.Screen.devicePixelRatio, renderGraph.backdropScale)
            onSourceRectChanged: if (!live) scheduleUpdate()
            onSourceItemChanged: if (!live) scheduleUpdate()
        }

        GlassBlurPass {
            id: horizontalBlur
            source: sample
            active: renderGraph.gates.blurActive
            extentUv: Qt.vector2d(renderGraph.Glass.blurRadius / Math.max(1, width), 0)
        }

        GlassBlurPass {
            id: verticalBlur
            source: horizontalBlur
            active: renderGraph.gates.blurActive
            extentUv: Qt.vector2d(0, renderGraph.Glass.blurRadius / Math.max(1, height))
        }

        GlassBlurPass {
            id: horizontalShadow
            source: mask
            active: renderGraph.gates.shadowActive
            extentUv: Qt.vector2d(renderGraph.Glass.shadowRadius / Math.max(1, width), 0)
        }

        GlassBlurPass {
            id: verticalShadow
            source: horizontalShadow
            active: renderGraph.gates.shadowActive
            extentUv: Qt.vector2d(0, renderGraph.Glass.shadowRadius / Math.max(1, height))
        }

        ShaderEffect {
            objectName: "glassMaterial"
            anchors.fill: parent
            visible: renderGraph.materialActive
            property Item source: mask
            property Item backdrop: renderGraph.blurredBackdrop ? renderGraph.blurredBackdrop.texture
                : (renderGraph.gates.blurActive ? verticalBlur : sample)
            property Item shadowMask: verticalShadow
            property color tint: tracker.status === Glass.Ready ? renderGraph.Glass.tint : renderGraph.Glass.resolvedFallbackColor
            property real saturationLift: renderGraph.Glass.saturationLift
            property real brightnessLift: renderGraph.Glass.brightnessLift
            property real hasBackdrop: (renderGraph.gates.sampleBackdrop || (renderGraph.blurredBackdrop && tracker.status === Glass.Ready)) ? 1 : 0
            property vector2d edgeStep: GlassLogic.edgeSampleStep(renderGraph.Glass.edgeWidth, crop.width, crop.height)
            property color edgeTint: renderGraph.Glass.edgeTint
            property vector4d adaptiveWeights: renderGraph.Glass.adaptiveWeights
            property real adaptivePivot: renderGraph.Glass.adaptivePivot
            property real glassEnabled: renderGraph.Glass.frosted ? 1 : 0
            property real dropShadowEnabled: renderGraph.Glass.dropShadow ? 1 : 0
            property real dropShadowOpacity: renderGraph.gates.dropShadowActive ? renderGraph.Glass.shadowOpacity : 0
            property real dropShadowAdaptive: (renderGraph.Glass.adaptiveMode === Glass.Shadow || renderGraph.Glass.adaptiveMode === Glass.EdgeShadow) ? 1 : 0
            property vector2d shadowOffset: GlassLogic.shadowOffsetUv(renderGraph.Glass.shadowOffsetY, crop.height)
            property vector4d backdropUvRect: renderGraph.blurredBackdrop ? tracker.uvRect : Qt.vector4d(0, 0, 1, 1)
            fragmentShader: "qrc:/qt/qml/GlassQml/shaders/glass-material.frag.qsb"
        }

        ShaderEffectSource {
            id: mask
            anchors.fill: parent
            visible: false
            // Keep content live when switching between drawing it and sampling its alpha.
            hideSource: true
            sourceItem: renderGraph.materialActive ? maskLayer : null
        }

        Item {
            id: maskLayer
            anchors.fill: parent

            Item {
                id: maskHolder
                anchors.fill: parent
                anchors.margins: renderGraph.gates.renderPadding
            }
        }
    }
}
