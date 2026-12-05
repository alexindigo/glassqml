// SPDX-FileCopyrightText: 2026 Alex Indigo
// SPDX-License-Identifier: LGPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import QtTest
import GlassQml
import "PixelProbe.js" as PixelProbe

Rectangle {
    id: root
    width: 240
    height: 200
    color: "black"

    Component {
        id: backdropComponent
        Rectangle {
            id: scene
            anchors.fill: parent
            color: "black"
            property bool stripes: false
            property bool redBand: false
            Repeater {
                model: scene.stripes ? Math.ceil(scene.width / 4) : 0
                Rectangle {
                    required property int index
                    x: index * 4
                    width: 2
                    height: scene.height
                    color: "white"
                }
            }
            Rectangle { visible: scene.redBand; x: 24; width: 100; height: parent.height; color: "red" }
        }
    }

    Component {
        id: glyphComponent
        GlassText { x: 50; y: 24; text: "O"; font.family: "DejaVu Sans"; font.pixelSize: 120 }
    }

    Component { id: containerComponent; Item {} }

    TestCase {
        name: "GlassMaterialPixels"
        when: windowShown

        function initTestCase() {
            if (root.GraphicsInfo.shaderType !== GraphicsInfo.RhiShader)
                fail("native tests need the RHI renderer")
        }

        function frame() {
            root.Window.window.update()
            verify(waitForRendering(root))
            return grabImage(root)
        }

        function frameDiff(a, b) {
            return PixelProbe.maxDiff(a, b, Qt.rect(0, 0, a.width, a.height))
        }

        function glyphOn(backdrop, parent) {
            const glyph = createTemporaryObject(glyphComponent, parent, { backdrop })
            tryCompare(glyph, "backdropStatus", Glass.Ready)
            return glyph
        }

        function firstStroke(image, y, ambient) {
            const row = PixelProbe.scanRow(image, y)
            const first = row.findIndex(value => value > ambient)
            const end = row.findIndex((value, x) => x > first && value === ambient)
            verify(first > 3 && end > first + 6)
            return { first, end, center: Math.floor((first + end) / 2) }
        }

        function test_transparentGlassIsIdentity() {
            const scene = createTemporaryObject(backdropComponent, root, { stripes: true })
            const bare = frame()
            const glyph = glyphOn(scene, root)
            glyph.Glass.apply({ tintOpacity: 0, edgeOpacity: 0, saturationLift: 0,
                brightnessLift: 0, blurRadius: 0, adaptiveMode: Glass.Off })
            verify(glyph.materialActive)
            verify(frameDiff(bare, frame()) <= 1)
        }

        function test_outsideMaskUntouched() {
            const scene = createTemporaryObject(backdropComponent, root, { stripes: true })
            const bare = frame()
            const glyph = glyphOn(scene, root)
            glyph.Glass.apply({ adaptiveMode: Glass.Off, dropShadow: false })
            const glass = frame()
            const padding = glyph.Glass.blurRadius
            verify(frameDiff(bare, glass) > 0)
            // Regions outside the padded glyph rectangle (the shader's entire crop).
            const left = Math.floor(glyph.x - padding)
            const top = Math.floor(glyph.y - padding)
            const right = Math.ceil(glyph.x + glyph.width + padding)
            const bottom = Math.ceil(glyph.y + glyph.height + padding)
            for (const rect of [Qt.rect(0, 0, left, bare.height), Qt.rect(right, 0, bare.width - right, bare.height),
                               Qt.rect(left, 0, right - left, top), Qt.rect(left, bottom, right - left, bare.height - bottom)])
                compare(PixelProbe.maxDiff(bare, glass, rect), 0)
        }

        function test_blurReachesBackdrop() {
            const scene = createTemporaryObject(backdropComponent, root, { color: "#808080" })
            const glyph = glyphOn(scene, root)
            glyph.Glass.apply({ blurRadius: 0, adaptiveMode: Glass.Off, edgeOpacity: 0 })
            const flat = frame()
            const y = PixelProbe.centerRow(glyph, root, flat)
            const stroke = firstStroke(flat, y, 128)
            scene.color = "black"
            scene.stripes = true
            const sharp = PixelProbe.scanRow(frame(), y).slice(stroke.first + 2, stroke.end - 2)
            glyph.Glass.blurRadius = 8
            const blurred = PixelProbe.scanRow(frame(), y).slice(stroke.first + 2, stroke.end - 2)
            verify(PixelProbe.stddev(sharp) > 0)
            verify(PixelProbe.stddev(blurred) < 0.25 * PixelProbe.stddev(sharp))
            scene.redBand = true
            const colored = frame()
            verify(colored.red(stroke.center, y) > colored.green(stroke.center, y))
        }

        function test_defaultShadowAdaptsBrightNotDark() {
            const scene = createTemporaryObject(backdropComponent, root, { color: "#263447" })
            const glyph = glyphOn(scene, root)
            const dark = frame()
            glyph.Glass.adaptiveMode = Glass.Off
            compare(frameDiff(dark, frame()), 0)
            scene.color = "#dddddd"
            const off = frame()
            const y = PixelProbe.centerRow(glyph, root, off)
            const stroke = firstStroke(off, y, 221)
            glyph.Glass.adaptiveMode = undefined
            const adapted = frame()
            verify(adapted.red(stroke.first - 3, y) <= off.red(stroke.first - 3, y) - 5)
            compare(adapted.pixel(stroke.center, y), off.pixel(stroke.center, y))
        }

        function test_ancestorMoveKeepsAlignment() {
            const scene = createTemporaryObject(backdropComponent, root, { stripes: true })
            const container = createTemporaryObject(containerComponent, root)
            glyphOn(scene, container)
            const before = frame()
            container.x = 17
            container.y = 9
            const moved = frame()
            verify(frameDiff(before, moved) > 1)
            container.visible = false
            const fresh = createTemporaryObject(containerComponent, root, { x: 17, y: 9 })
            glyphOn(scene, fresh)
            verify(frameDiff(moved, frame()) <= 1)
        }

        function test_recursiveBackdropFallsBack() {
            const scene = createTemporaryObject(backdropComponent, root, { color: "black" })
            ignoreWarning("GlassQml: the backdrop contains this glass item; use a sibling backdrop (see README, Backdrop rules)")
            const glyph = createTemporaryObject(glyphComponent, scene, { backdrop: scene })
            glyph.Glass.apply({ tintColor: "red", tintOpacity: 0.5, edgeOpacity: 0 })
            tryCompare(glyph, "backdropStatus", Glass.Recursive)
            const image = frame()
            const row = PixelProbe.scanRow(image, PixelProbe.centerRow(glyph, root, image))
            fuzzyCompare(Math.max(...row), 128, 1)
        }
    }
}
