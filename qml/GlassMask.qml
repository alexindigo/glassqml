// SPDX-FileCopyrightText: 2026 Alex Indigo
// SPDX-License-Identifier: LGPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import GlassQml

Item {
    id: root

    property alias backdrop: renderGraph.backdrop
    property alias blurredBackdrop: renderGraph.blurredBackdrop
    property alias backdropLive: renderGraph.backdropLive
    property alias backdropScale: renderGraph.backdropScale
    readonly property alias backdropStatus: renderGraph.backdropStatus
    readonly property alias materialActive: renderGraph.materialActive
    // Only alpha matters for the shader; fallback draws the content as-is.
    readonly property color contentColor: renderGraph.materialActive ? "white" : root.Glass.resolvedFallbackColor
    default property alias content: contentHolder.data

    implicitWidth: contentHolder.childrenRect.width
    implicitHeight: contentHolder.childrenRect.height

    function refreshBackdrop(): void {
        renderGraph.refreshBackdrop()
    }

    data: GlassLayer {
        id: renderGraph
        anchors.fill: parent

        Item {
            id: contentHolder
            anchors.centerIn: parent
            width: childrenRect.width
            height: childrenRect.height
        }
    }
}
