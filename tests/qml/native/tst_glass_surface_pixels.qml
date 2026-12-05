// SPDX-FileCopyrightText: 2026 Alex Indigo
// SPDX-License-Identifier: LGPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import QtTest
import GlassQml
import "PixelProbe.js" as PixelProbe

Item {
    id: root
    width: 240
    height: 190

    Rectangle { id: scene; anchors.fill: parent; color: "#808080" }
    Component {
        id: surfaceComponent
        GlassSurface { x: 48; y: 38; width: 128; height: 112; backdrop: scene; Glass.adaptiveMode: Glass.Off }
    }
    Component {
        id: customMask
        Item {
            Rectangle { anchors.centerIn: parent; width: 40; height: 40; color: "white" }
        }
    }
    Component { id: contentComponent; Rectangle { x: 24; y: 18; width: 30; height: 30; color: "red" } }

    TestCase {
        name: "GlassSurfacePixels"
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

        function test_fillIsTintOverBlurredBackdrop() {
            const pane = createTemporaryObject(surfaceComponent, root)
            pane.Glass.edgeOpacity = 0
            tryCompare(pane, "backdropStatus", Glass.Ready)
            fuzzyCompare(frame().red(pane.x + 64, pane.y + 56), PixelProbe.expectedFill(128), 2)
        }

        function test_roundedCornerIsTransparent() {
            const pane = createTemporaryObject(surfaceComponent, root, { radius: 24 })
            const image = frame()
            compare(image.red(pane.x + 2, pane.y + 2), 128)
            verify(image.red(pane.x + 24, pane.y + 24) > 128)
        }

        function test_perCornerRadius() {
            const pane = createTemporaryObject(surfaceComponent, root, { radius: 24, topLeftRadius: 0 })
            const image = frame()
            verify(image.red(pane.x + 1, pane.y + 1) > 128)
            compare(image.red(pane.x + pane.width - 2, pane.y + 1), 128)
        }

        function test_customMaskItem() {
            const mask = createTemporaryObject(customMask, root)
            const pane = createTemporaryObject(surfaceComponent, root, { maskItem: mask })
            const image = frame()
            verify(image.red(pane.x + 64, pane.y + 56) > 128)
            compare(image.red(pane.x + 40, pane.y + 56), 128)
            compare(image.red(pane.x + 64, pane.y + 80), 128)
        }

        function test_contentDrawsAboveGlass() {
            const pane = createTemporaryObject(surfaceComponent, root)
            const content = createTemporaryObject(contentComponent, pane.contentItem)
            const image = frame()
            compare(image.pixel(pane.x + content.x + 10, pane.y + content.y + 10), Qt.rgba(1, 0, 0, 1))
        }

        function test_noBackdropDrawsTintAndRim() {
            scene.color = "#202020"
            const pane = createTemporaryObject(surfaceComponent, root, { backdrop: null })
            verify(pane.materialActive)
            compare(pane.backdropStatus, Glass.NoBackdrop)
            const image = frame()
            const center = image.red(pane.x + 64, pane.y + 56)
            fuzzyCompare(center, 0.25 * 255 + 0.75 * 32, 1)
            verify(image.red(pane.x, pane.y + 56) > center)
            scene.color = "#808080"
        }
    }
}
