// SPDX-FileCopyrightText: 2026 Alex Indigo
// SPDX-License-Identifier: LGPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import GlassQml

Item {
    id: root

    property alias backdrop: layer.backdrop
    property alias blurredBackdrop: layer.blurredBackdrop
    property alias backdropLive: layer.backdropLive
    property alias backdropScale: layer.backdropScale
    readonly property alias backdropStatus: layer.backdropStatus
    readonly property alias materialActive: layer.materialActive
    // Only alpha matters for the shader; fallback draws the content as-is.
    readonly property color contentColor: layer.materialActive ? "white" : root.Glass.resolvedFallbackColor
    default property alias content: contentHolder.data

    implicitWidth: contentHolder.childrenRect.width
    implicitHeight: contentHolder.childrenRect.height

    function refreshBackdrop(): void {
        layer.refreshBackdrop()
    }

    data: GlassLayer {
        id: layer
        anchors.fill: parent

        Item {
            id: contentHolder
            anchors.centerIn: parent
            width: childrenRect.width
            height: childrenRect.height
        }
    }
}
