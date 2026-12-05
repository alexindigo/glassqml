// SPDX-FileCopyrightText: 2026 Alex Indigo
// SPDX-License-Identifier: LGPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import GlassQml

Item {
    id: shared

    property Item source: null
    property rect region: Qt.rect(0, 0, 0, 0)
    property int blurRadius: shared.Glass.blurRadius
    property bool live: true
    property real textureScale: 1
    readonly property rect effectiveRegion: GlassLogic.effectiveRegion(shared.region,
        shared.source ? Qt.size(shared.source.width, shared.source.height) : Qt.size(0, 0))
    readonly property Item texture: blurActive ? verticalBlur : sample
    readonly property bool captureActive: shared.source !== null && width > 0 && height > 0
        && shared.GraphicsInfo.api !== GraphicsInfo.Software
    readonly property bool blurActive: captureActive && blurRadius > 0

    width: effectiveRegion.width
    height: effectiveRegion.height

    function refresh(): void {
        sample.scheduleUpdate()
    }

    ShaderEffectSource {
        id: sample
        anchors.fill: parent
        visible: false
        sourceItem: shared.captureActive ? shared.source : null
        sourceRect: shared.effectiveRegion
        live: shared.live
        textureSize: GlassLogic.textureSize(Qt.size(width, height), shared.Screen.devicePixelRatio, shared.textureScale)
        onSourceRectChanged: if (!live) scheduleUpdate()
        onSourceItemChanged: if (!live) scheduleUpdate()
    }

    GlassBlurPass {
        id: horizontalBlur
        source: sample
        active: shared.blurActive
        extentUv: Qt.vector2d(shared.blurRadius / Math.max(1, width), 0)
    }

    GlassBlurPass {
        id: verticalBlur
        source: horizontalBlur
        active: shared.blurActive
        extentUv: Qt.vector2d(0, shared.blurRadius / Math.max(1, height))
    }
}
