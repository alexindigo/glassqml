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
    readonly property color contentColor: layer.materialActive ? "white" : root.Glass.resolvedFallbackColor
    property real radius: 0
    property real topLeftRadius: -1
    property real topRightRadius: -1
    property real bottomLeftRadius: -1
    property real bottomRightRadius: -1
    property Item maskItem: null
    readonly property alias contentItem: contentItem
    default property alias content: contentItem.data

    function refreshBackdrop(): void {
        layer.refreshBackdrop()
    }

    function cornerRadius(value: real): real {
        return value >= 0 ? value : root.radius
    }

    function adoptMaskItem(item: Item): void {
        const previous = state.adoptedMask
        if (previous === item || !layer)
            return
        if (previous) {
            // Detach without retaining the sizing bindings or taking ownership.
            previous.width = previous.width
            previous.height = previous.height
            previous.parent = null
        }
        state.adoptedMask = item
        if (item) {
            item.parent = layer.maskHolder
            item.x = 0
            item.y = 0
            item.width = Qt.binding(function maskWidth() { return layer.maskHolder.width })
            item.height = Qt.binding(function maskHeight() { return layer.maskHolder.height })
        }
    }

    onMaskItemChanged: adoptMaskItem(maskItem)
    Component.onCompleted: adoptMaskItem(maskItem)

    data: [
        QtObject { id: state; property Item adoptedMask: null },
        GlassLayer {
            id: layer
            anchors.fill: parent

            Rectangle {
                objectName: "glassSurfaceMask"
                anchors.fill: parent
                visible: root.maskItem === null
                color: root.contentColor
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
