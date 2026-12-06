// SPDX-FileCopyrightText: 2026 Alex Indigo
// SPDX-License-Identifier: LGPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import QtTest
import GlassQml

Rectangle {
    id: root
    width: 550
    height: 440
    color: "black"

    Component {
        id: glyphs
        GlassText {
            x: 20
            y: 20
            text: "09"
            font.family: "DejaVu Sans"
            font.pixelSize: 340
            font.bold: false
        }
    }

    TestCase {
        name: "GlassGlyphCurves"
        when: windowShown

        function frame() {
            root.Window.window.update()
            verify(waitForRendering(root))
            return grabImage(root)
        }

        function test_roundedRim() {
            const glass = createTemporaryObject(glyphs, root)
            verify(glass.materialActive, "requires a native glass renderer")
            const label = findChild(glass, "glassTextLabel") as Text
            verify(label !== null)
            compare(label.fontInfo.family, "DejaVu Sans")
            const actual = frame()

            // Keep the mask crop, tint and 1 px rim identical. NativeRendering
            // rasterizes the original outlines, rather than an SDF atlas.
            label.renderType = Text.NativeRendering
            const reference = frame()
            compare(actual.width, reference.width)
            compare(actual.height, reference.height)
            let error = 0
            let ink = 0
            let peak = 0
            for (let y = 0; y < reference.height; ++y) {
                for (let x = 0; x < reference.width; ++x) {
                    const expected = reference.red(x, y)
                    error += Math.abs(actual.red(x, y) - expected)
                    ink += expected
                    peak = Math.max(peak, expected)
                }
            }
            verify(peak > 90, "Reference must contain the bright rim, not just the 25% fill")
            const relativeError = error / ink
            // DejaVu Sans has different outline/AA differences than the
            // upstream Bebas Neue fixture: 4.54% in curve mode, 6.71% in SDF.
            verify(relativeError < 0.055,
                `Frosted contour differs from the antialiased reference by ${(relativeError * 100).toFixed(2)}%`)
        }
    }
}
