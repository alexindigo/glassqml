// SPDX-FileCopyrightText: 2026 Alex Indigo
// SPDX-License-Identifier: LGPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import QtTest
import GlassQml
import "PixelProbe.js" as PixelProbe

Rectangle {
    id: root
    width: 340
    height: 200
    color: "black"

    Component {
        id: sceneComponent
        Rectangle {
            id: scene
            anchors.fill: parent
            color: "black"
            property bool stripes: false
            property bool split: false
            Rectangle {
                visible: scene.split
                anchors.right: parent.right
                width: parent.width / 2
                height: parent.height
                color: "#dddddd"
            }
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
        }
    }
    Component { id: sharedComponent; GlassBackdrop {} }
    Component {
        id: textComponent
        GlassText {
            x: 30; y: 30
            text: "O"
            font.family: "DejaVu Sans"
            font.pixelSize: 120
            Glass.adaptiveMode: Glass.Off
        }
    }
    Component {
        id: paneComponent
        GlassSurface {
            x: 30; y: 30; width: 80; height: 80
            Glass.adaptiveMode: Glass.Off
        }
    }

    TestCase {
        name: "GlassSharingPixels"
        when: windowShown

        function initTestCase() {
            if (root.GraphicsInfo.shaderType !== GraphicsInfo.RhiShader)
                fail("native tests need the RHI renderer")
        }

        function frame() {
            // Drain a swap already pending from before the change, then wait
            // for a sync of the capture and its consumer in the same frame.
            root.Window.window.update()
            verify(waitForRendering(root))
            root.Window.window.update()
            verify(waitForRendering(root))
            return grabImage(root)
        }

        function centerPixel(pane) {
            return frame().red(pane.x + pane.width / 2, pane.y + pane.height / 2)
        }

        function test_sharedMatchesOwnCapture() {
            const scene = createTemporaryObject(sceneComponent, root, { stripes: true })
            const a = createTemporaryObject(textComponent, root, { backdrop: scene })
            const b = createTemporaryObject(textComponent, root, { backdrop: scene, x: 190 })
            const own = frame()
            const shared = createTemporaryObject(sharedComponent, root, { source: scene })
            for (const glyph of [a, b]) {
                glyph.blurredBackdrop = shared
                // The shared radius must win even if the items request no blur.
                glyph.Glass.blurRadius = 0
                tryCompare(glyph, "backdropStatus", Glass.Ready)
            }
            const interiors = []
            for (const glyph of [a, b]) {
                const y = PixelProbe.centerRow(glyph, root, own)
                const interior = Qt.rect(glyph.x + 18, y, 5, 1)
                verify(own.red(interior.x, y) > 100 && own.red(interior.x, y) < 230)
                interiors.push(interior)
            }
            // When switching providers, the first swap can still be from the
            // previous sync. Observe both consumers once the new chain renders.
            tryVerify(function sharedPixelsMatch() {
                const viaShared = frame()
                return interiors.every(rect => PixelProbe.maxDiff(own, viaShared, rect) <= 1)
            })
        }

        function test_staticBackdropWaitsForRefresh_data() {
            return [{ tag: "per-item", shared: false }, { tag: "shared", shared: true }]
        }

        function test_staticBackdropWaitsForRefresh(row) {
            const scene = createTemporaryObject(sceneComponent, root, { color: "#303030" })
            const pane = createTemporaryObject(paneComponent, root, { backdrop: scene, backdropLive: false })
            if (row.shared)
                pane.blurredBackdrop = createTemporaryObject(sharedComponent, root, { source: scene, live: false })
            tryCompare(pane, "backdropStatus", Glass.Ready)
            const old = centerPixel(pane)
            fuzzyCompare(old, PixelProbe.expectedFill(48), 2)
            scene.color = "#c0c0c0"
            compare(centerPixel(pane), old)
            pane.refreshBackdrop()
            fuzzyCompare(centerPixel(pane), PixelProbe.expectedFill(192), 2)
        }

        function test_staticBackdropFollowsMove() {
            const scene = createTemporaryObject(sceneComponent, root, { split: true })
            const pane = createTemporaryObject(paneComponent, root, { backdrop: scene, backdropLive: false })
            tryCompare(pane, "backdropStatus", Glass.Ready)
            fuzzyCompare(centerPixel(pane), PixelProbe.expectedFill(0), 2)
            pane.x = 210
            fuzzyCompare(centerPixel(pane), PixelProbe.expectedFill(221), 2)
        }

        function test_halfScaleStillFrosts() {
            const scene = createTemporaryObject(sceneComponent, root, { stripes: true })
            const glyph = createTemporaryObject(textComponent, root, { backdrop: scene })
            glyph.Glass.apply({ blurRadius: 0, edgeOpacity: 0 })
            const sharpFrame = frame()
            const y = PixelProbe.centerRow(glyph, root, sharpFrame)
            const sharp = PixelProbe.scanRow(sharpFrame, y).slice(glyph.x + 16, glyph.x + 24)
            glyph.backdropScale = 0.5
            glyph.Glass.blurRadius = 8
            const blurred = PixelProbe.scanRow(frame(), y).slice(glyph.x + 16, glyph.x + 24)
            verify(PixelProbe.stddev(sharp) > 0)
            verify(PixelProbe.stddev(blurred) < 0.25 * PixelProbe.stddev(sharp))
            verify(blurred.every(v => v > 100 && v < 230))
        }
    }
}
