// SPDX-FileCopyrightText: 2026 Alex Indigo
// SPDX-License-Identifier: LGPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import QtTest
import GlassQml
import "PixelProbe.js" as PixelProbe

Rectangle {
    id: root
    width: 320
    height: 240
    color: "black"
    Glass.adaptiveMode: Glass.Off

    Component {
        id: flatBackdrop
        Rectangle { anchors.fill: parent }
    }

    Component {
        id: frostComponent
        // Pin the glyph metrics used by the B0 edge and shadow thresholds.
        GlassText { font.family: "DejaVu Sans"; font.pixelSize: 120 }
    }

    Component {
        id: dateClock
        GlassMask {
            id: mask
            property alias dateText: date.text
            Column {
                Text {
                    id: date
                    objectName: "date"
                    anchors.horizontalCenter: parent.horizontalCenter
                    color: mask.contentColor
                    font.family: "DejaVu Sans"
                    font.pixelSize: 48
                    visible: text.length > 0
                }
                Text {
                    objectName: "clock"
                    anchors.horizontalCenter: parent.horizontalCenter
                    color: mask.contentColor
                    text: "O"
                    font.family: "DejaVu Sans"
                    font.pixelSize: 120
                    font.bold: true
                }
            }
        }
    }

    TestCase {
        name: "GlassTextPixels"
        when: windowShown

        function initTestCase() {
            if (root.GraphicsInfo.shaderType !== GraphicsInfo.RhiShader)
                fail("native tests need the RHI renderer")
        }

        function test_innerEdgeCoverage() {
            const frost = createTemporaryObject(frostComponent, root, {
                text: "O", x: 24, y: 24
            })
            verify(frost !== null)
            verify(frost.materialActive)
            verify(waitForRendering(frost))
            const frame = grabImage(root)
            const strokes = PixelProbe.strokes(PixelProbe.scanRow(frame, PixelProbe.centerRow(frost, root, frame)))
            compare(strokes.length, 2)
            for (const run of strokes) {
                verify(run.length > 6)
                fuzzyCompare(run[Math.floor(run.length / 2)], 64, 1)
                verify(Math.max(...run.slice(0, 3)) > 72)
                verify(Math.max(...run.slice(-3)) > 72)
            }
        }

        function scanAcrossGlyph(frost) {
            verify(waitForRendering(frost))
            const image = grabImage(root)
            return PixelProbe.scanRow(image, PixelProbe.centerRow(frost, root, image))
        }

        function test_plainFillAndDownwardShadow() {
            const scenery = createTemporaryObject(flatBackdrop, root, { color: "#808080" })
            const frost = createTemporaryObject(frostComponent, root, { backdrop: scenery, text: "O",
                x: 24, y: 24 })
            frost.Glass.apply({ frosted: false, tintOpacity: 0.60, dropShadow: true,
                shadowRadius: 3, shadowOffsetY: 2, shadowOpacity: 0 })
            fuzzyCompare(Math.max(...scanAcrossGlyph(frost)), 204, 1)
            const plain = grabImage(root)
            frost.Glass.shadowOpacity = 0.60
            fuzzyCompare(Math.max(...scanAcrossGlyph(frost)), 204, 1)
            const withShadow = grabImage(root)
            let top = plain.height, bottom = -1
            const bands = Array(plain.height).fill(0)
            for (let y = 0; y < plain.height; ++y) {
                for (let x = 0; x < plain.width; ++x) {
                    const value = plain.red(x, y)
                    if (value > 128) {
                        top = Math.min(top, y)
                        bottom = Math.max(bottom, y)
                    } else {
                        bands[y] += Math.max(0, value - withShadow.red(x, y))
                    }
                }
            }
            const below = PixelProbe.sum(bands.slice(bottom + 1))
            const above = PixelProbe.sum(bands.slice(0, top))
            verify(below > 0)
            verify(below > 2 * above)
        }

        function test_dropShadowAdaptation() {
            const scenery = createTemporaryObject(flatBackdrop, root, { color: "#dddddd" })
            const frost = createTemporaryObject(frostComponent, root, { backdrop: scenery, text: "O",
                x: 24, y: 24 })
            frost.Glass.apply({ dropShadow: true, shadowRadius: 3, shadowOffsetY: 2,
                adaptiveShadowStrength: 1 })
            const brightFixed = scanAcrossGlyph(frost)
            verify(Math.min(...brightFixed) < brightFixed[0] - 15)
            frost.Glass.adaptiveMode = Glass.Shadow
            compare(scanAcrossGlyph(frost), brightFixed)
            scenery.color = "#263447"
            const darkAdaptive = scanAcrossGlyph(frost)
            frost.Glass.adaptiveMode = Glass.Off
            const darkFixed = scanAcrossGlyph(frost)
            verify(Math.min(...darkFixed) < darkFixed[0] - 5)
            frost.Glass.shadowOpacity = 0
            compare(scanAcrossGlyph(frost), darkAdaptive)
        }

        function test_dateReturnsAfterSwitchingMaterials() {
            const dateText = "OOOOOO"
            const frost = createTemporaryObject(dateClock, root, {
                dateText, x: 24, y: 24
            })
            // The date is wider than the clock. Its right side is outside both
            // placements of the clock and must repaint when the date returns.
            const date = findChild(frost, "date")
            verify(date !== null)
            const corner = date.mapToItem(root, date.width * 0.75, 0)
            function hasDateInk() {
                const frame = grabImage(root)
                const x = Math.floor(corner.x * frame.width / root.width)
                const y = Math.floor(corner.y * frame.height / root.height)
                for (let row = y; row < y + 50 * frame.height / root.height; ++row) {
                    for (let col = x; col < x + 30 * frame.width / root.width; ++col) {
                        if (frame.red(col, row) > 0)
                            return true
                    }
                }
                return false
            }
            tryVerify(hasDateInk)
            frost.Glass.frosted = false
            frost.Glass.dropShadow = true
            frost.dateText = ""
            tryVerify(() => !hasDateInk())
            frost.Glass.frosted = true
            frost.Glass.dropShadow = false
            frost.dateText = dateText
            tryVerify(hasDateInk)
        }

        function test_adaptiveMaterial_data() {
            return [
                {tag: "no scenery", gray: -1, result: "same"},
                {tag: "dark scenery", gray: 0.16, result: "same"},
                {tag: "bright scenery", gray: 0.70, result: "darker"}
            ]
        }

        function test_adaptiveMaterial(data) {

            const scenery = data.gray < 0 ? null : createTemporaryObject(flatBackdrop, root, {
                color: Qt.rgba(data.gray, data.gray, data.gray, 1)
            })
            const frost = createTemporaryObject(frostComponent, root, {
                backdrop: scenery, text: "O", x: 24, y: 24
            })
            const original = scanAcrossGlyph(frost)
            frost.Glass.adaptiveDarkenStrength = 1
            frost.Glass.adaptiveMode = Glass.DarkenFill
            const adapted = scanAcrossGlyph(frost)
            if (data.result === "same") {
                compare(adapted, original)
                return
            }

            // Find the first stroke in the adapted glyph; its outline should be
            // darker than its own fill, which should be darker than the backdrop.
            const ambient = original[0]
            const start = adapted.findIndex(value => value < ambient - 2)
            verify(start > 0)
            const end = adapted.findIndex((value, x) => x > start && value === ambient)
            verify(end > start + 6)
            const center = Math.floor((start + end) / 2)
            verify(original[center] > ambient)
            verify(adapted[center] < ambient)
            const darkening = original[center] - adapted[center]
            verify(darkening >= 60, `expected at least 60/255 less red in the fill, got ${darkening}/255`)
            verify(Math.min(...adapted.slice(start, start + 3)) < adapted[center])

            frost.Glass.adaptivePivot = 1
            const raisedPivot = scanAcrossGlyph(frost)
            verify(raisedPivot[center] > adapted[center])
            frost.Glass.adaptiveDarkenStrength = 0
            compare(scanAcrossGlyph(frost), original)
        }

        function test_adaptiveContrastZones_data() {
            return [
                {tag: "edge", mode: Glass.Edge, rim: true, halo: false, fill: false},
                {tag: "shadow", mode: Glass.Shadow, rim: false, halo: true, fill: false},
                {tag: "vibrancy", mode: Glass.Vibrancy, rim: false, halo: false, fill: true},
                {tag: "edge and shadow", mode: Glass.EdgeShadow, rim: true, halo: true, fill: false}
            ]
        }

        function test_adaptiveContrastZones(data) {

            const scenery = createTemporaryObject(flatBackdrop, root, { color: "#d1c2ab" })
            const frost = createTemporaryObject(frostComponent, root, {
                backdrop: scenery, text: "O", x: 24, y: 24
            })
            // The shadow must fit its crop even without backdrop blur.
            frost.Glass.blurRadius = 0
            const off = scanAcrossGlyph(frost)
            const ambient = off[0]
            const first = off.findIndex(value => value > ambient)
            const end = off.findIndex((value, x) => x > first && value === ambient)
            verify(first > 12 && end > first + 6)
            const middle = Math.floor((first + end) / 2)
            frost.Glass.adaptiveMode = data.mode
            const adapted = scanAcrossGlyph(frost)

            compare(adapted[middle] < off[middle] - 5, data.fill)
            if (data.fill) {
                const image = grabImage(root)
                const y = PixelProbe.centerRow(frost, root, image)
                const red = image.red(middle, y)
                const green = image.green(middle, y)
                const blue = image.blue(middle, y)
                verify(red > green && green > blue)
                verify(red - blue > image.red(0, y) - image.blue(0, y))
                verify((red + blue) / 2 >= 0.52 * 255)
            } else {
                compare(adapted[middle], off[middle])
            }
            // The first device pixel can have little ink at a curved edge.
            // Measure the rim and halo extents in logical pixels.
            const dpr = root.Screen.devicePixelRatio
            const px = logical => Math.round(logical * dpr)
            if (data.rim) {
                const darkRim = adapted.slice(first, first + px(2)).filter(value => value < ambient - 5)
                verify(darkRim.length >= px(1))
            } else if (!data.fill) {
                compare(adapted[first + 1], off[first + 1])
            }
            if (data.halo) {
                verify(adapted[first - px(2)] < adapted[first - px(5)])
                verify(adapted[first - px(5)] < ambient)
            } else {
                compare(adapted.slice(0, first), off.slice(0, first))
            }
            compare(adapted[first - px(13)], ambient)

            scenery.color = "#263447"
            const darkAdapted = scanAcrossGlyph(frost)
            frost.Glass.adaptiveMode = Glass.Off
            compare(darkAdapted, scanAcrossGlyph(frost))
        }

    }
}
