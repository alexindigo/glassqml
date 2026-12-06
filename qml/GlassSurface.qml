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
    readonly property color contentColor: renderGraph.materialActive ? "white" : root.Glass.resolvedFallbackColor
    property real radius: 0
    property real topLeftRadius: -1
    property real topRightRadius: -1
    property real bottomLeftRadius: -1
    property real bottomRightRadius: -1
    property Item maskItem: null
    readonly property alias contentItem: contentItem
    default property alias content: contentItem.data

    function refreshBackdrop(): void {
        renderGraph.refreshBackdrop()
    }

    function cornerRadius(value: real): real {
        return value >= 0 ? value : root.radius
    }

    function adoptMaskItem(item: Item): void {
        const previous = maskState.adoptedMask
        if (previous === item || !renderGraph)
            return
        if (previous) {
            // Detach without retaining the sizing bindings or taking ownership.
            previous.width = previous.width
            previous.height = previous.height
            previous.parent = null
        }
        maskState.adoptedMask = item
        if (item) {
            item.parent = renderGraph.maskHolder
            item.x = 0
            item.y = 0
            item.width = Qt.binding(function maskWidth() { return renderGraph.maskHolder.width })
            item.height = Qt.binding(function maskHeight() { return renderGraph.maskHolder.height })
        }
    }

    onMaskItemChanged: adoptMaskItem(maskItem)
    Component.onCompleted: adoptMaskItem(maskItem)

    data: [
        QtObject { id: maskState; property Item adoptedMask: null },
        GlassLayer {
            id: renderGraph
            anchors.fill: parent

            Rectangle {
                objectName: "glassSurfaceMask"
                anchors.fill: parent
                visible: root.maskItem === null
                color: root.contentColor
                antialiasing: true
                border.width: !root.materialActive && root.Glass.frosted ? root.Glass.edgeWidth : 0
                border.color: root.Glass.edgeTint
                radius: root.radius
                topLeftRadius: root.cornerRadius(root.topLeftRadius)
                topRightRadius: root.cornerRadius(root.topRightRadius)
                bottomLeftRadius: root.cornerRadius(root.bottomLeftRadius)
                bottomRightRadius: root.cornerRadius(root.bottomRightRadius)
            }
        },
        Item { id: contentItem; anchors.fill: parent }
    ]
}
