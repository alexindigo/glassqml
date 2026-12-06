// SPDX-FileCopyrightText: 2026 Alex Indigo
// SPDX-License-Identifier: LGPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import GlassQml

GlassMask {
    id: root

    property alias text: label.text
    property alias font: label.font
    property alias horizontalAlignment: label.horizontalAlignment
    property alias verticalAlignment: label.verticalAlignment
    property alias wrapMode: label.wrapMode
    property alias elide: label.elide
    property alias lineHeight: label.lineHeight
    property alias lineHeightMode: label.lineHeightMode
    property alias maximumLineCount: label.maximumLineCount
    property alias textFormat: label.textFormat
    readonly property alias contentWidth: label.contentWidth
    readonly property alias contentHeight: label.contentHeight

    // Keep the natural implicit width even when the actual label wraps.
    implicitWidth: label.implicitWidth

    function labelWidth(wrapMode: int, elide: int, ownWidth: real, implicit: real): real {
        return wrapMode !== Text.NoWrap || elide !== Text.ElideNone ? ownWidth : implicit
    }

    Text {
        id: label
        objectName: "glassTextLabel"
        color: root.contentColor
        textFormat: Text.PlainText
        // Rasterize the outlines into the alpha mask at output scale. The
        // default distance-field glyphs can facet the rim at large sizes.
        renderType: Text.CurveRendering
        font.bold: true
        width: root.labelWidth(label.wrapMode, label.elide, root.width, label.implicitWidth)
    }
}
