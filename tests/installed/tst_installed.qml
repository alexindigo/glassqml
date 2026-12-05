// SPDX-FileCopyrightText: 2026 Alex Indigo
// SPDX-License-Identifier: LGPL-3.0-or-later
import QtQuick
import QtTest
import GlassQml

Rectangle {
    id: fixture
    width: 180
    height: 150
    color: "black"
    Glass.tintOpacity: 0.45
    Glass.adaptiveMode: Glass.Off
    Glass.brightnessLift: 0

    Rectangle { id: scenery; anchors.fill: parent; color: "black" }
    GlassBackdrop { id: shared; source: scenery }
    GlassMask { id: custom; backdrop: scenery; visible: false }
    GlassSurface { id: panel; blurredBackdrop: shared; visible: false }

    GlassText {
        id: title
        anchors.centerIn: parent
        backdrop: scenery
        text: "\u2588"
        font.family: "DejaVu Sans"
        font.pixelSize: 76
    }

    TestCase {
        name: "InstalledGlassQml"
        when: windowShown

        function test_importAndRender() {
            compare(title.Glass.tintOpacity, 0.45)
            compare(custom.backdrop, scenery)
            compare(panel.blurredBackdrop.source, scenery)
            compare(shared.effectiveRegion, Qt.rect(0, 0, fixture.width, fixture.height))
            compare(title.backdropStatus, Glass.Ready)
            verify(title.materialActive)
            tryVerify(function tintedGlyphRendered() {
                const frame = grabImage(fixture)
                const glyph = frame.pixel(90, 75)
                const backdrop = frame.pixel(10, 10)
                return backdrop.r < 0.03 && glyph.r > 0.15 && glyph.r < 0.85
            }, 5000, "The glyph must be translucent glass over the black backdrop")
        }
    }
}
