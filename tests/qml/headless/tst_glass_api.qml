// SPDX-FileCopyrightText: 2026 Alex Indigo
// SPDX-License-Identifier: LGPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import QtTest
import GlassQml

Item {
    id: root
    width: 320
    height: 240

    Component {
        id: textComponent
        GlassText {}
    }

    Component {
        id: maskComponent
        GlassMask {
            id: mask
            Rectangle { objectName: "ink"; width: 20; height: 10; color: mask.contentColor }
        }
    }

    TestCase {
        name: "GlassApi"
        when: windowShown

        function test_textAliasesAndFallback() {
            const text = createTemporaryObject(textComponent, root, { text: "wrap this into several lines" })
            const label = findChild(text, "glassTextLabel")
            verify(label !== null)
            verify(text.font.bold)
            compare(text.textFormat, Text.PlainText)
            text.width = 65
            text.font.pixelSize = 18
            text.wrapMode = Text.WordWrap
            text.horizontalAlignment = Text.AlignRight
            text.verticalAlignment = Text.AlignBottom
            text.elide = Text.ElideRight
            text.lineHeight = 20
            text.lineHeightMode = Text.FixedHeight
            text.maximumLineCount = 2
            text.textFormat = Text.StyledText
            text.Glass.fallbackColor = "red"
            compare(label.text, text.text)
            compare(label.font.pixelSize, 18)
            compare(label.wrapMode, Text.WordWrap)
            compare(label.horizontalAlignment, Text.AlignRight)
            compare(label.verticalAlignment, Text.AlignBottom)
            compare(label.elide, Text.ElideRight)
            compare(label.lineHeight, 20)
            compare(label.lineHeightMode, Text.FixedHeight)
            compare(label.maximumLineCount, 2)
            compare(label.textFormat, Text.StyledText)
            compare(label.width, text.width)
            compare(text.contentWidth, label.contentWidth)
            compare(text.contentHeight, label.contentHeight)
            verify(!text.materialActive)
            compare(label.color, text.Glass.resolvedFallbackColor)
        }

        function test_labelWidth_data() {
            return [
                { tag: "natural", wrap: Text.NoWrap, elide: Text.ElideNone, expected: 125 },
                { tag: "wrap", wrap: Text.WordWrap, elide: Text.ElideNone, expected: 65 },
                { tag: "elide", wrap: Text.NoWrap, elide: Text.ElideRight, expected: 65 },
                { tag: "both", wrap: Text.WrapAnywhere, elide: Text.ElideRight, expected: 65 }
            ]
        }

        function test_labelWidth(row) {
            const text = createTemporaryObject(textComponent, root)
            compare(text.labelWidth(row.wrap, row.elide, 65, 125), row.expected)
        }

        function test_maskContent() {
            const mask = createTemporaryObject(maskComponent, root)
            mask.Glass.fallbackColor = "blue"
            compare(mask.contentColor, mask.Glass.resolvedFallbackColor)
            compare(findChild(mask, "ink").color, mask.contentColor)
            compare(mask.implicitWidth, 20)
            compare(mask.implicitHeight, 10)
        }

        function test_gatesKeys() {
            const gates = GlassLogic.gates({ frosted: true, status: Glass.Ready, sharedBackdrop: false,
                blurRadius: 8, edgeOpacity: 0.4, dropShadow: false, shadowOpacity: 0.6,
                mode: Glass.Off, weights: Qt.vector4d(0, 0, 0, 0), shadowRadius: 12,
                shadowOffsetY: 0, softwareRenderer: true })
            compare(Object.keys(gates).sort(), ["blurActive", "dropShadowActive", "materialActive",
                "padding", "renderPadding", "sampleBackdrop", "shadowActive"])
            verify(!gates.materialActive)
        }
    }
}
