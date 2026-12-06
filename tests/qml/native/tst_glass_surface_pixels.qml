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
    Component { id: textComponent; GlassText { text: "09" } }
    Component {
        id: wheelsComponent
        GlassSurface {
            id: wheelGlass
            x: 56; y: 40; width: 96; height: 96
            backdrop: scene
            Glass.adaptiveMode: Glass.Off
            Glass.blurRadius: 0
            Glass.dropShadow: true
            Glass.shadowRadius: 8
            Glass.shadowOffsetY: 5
            property alias minuteAngle: minuteWheel.rotation
            property alias secondAngle: secondWheel.rotation
            property alias secondVisible: secondWheel.visible

            maskItem: Item {
                Item {
                    id: minuteWheel
                    anchors.fill: parent
                    layer.enabled: wheelGlass.materialActive
                    layer.smooth: true
                    Rectangle { x: 62; y: 44; width: 12; height: 8; color: wheelGlass.contentColor }
                }
                Item {
                    id: secondWheel
                    anchors.fill: parent
                    layer.enabled: wheelGlass.materialActive
                    layer.smooth: true
                    Rectangle { x: 22; y: 44; width: 12; height: 8; color: wheelGlass.contentColor }
                }
            }
        }
    }
    Component {
        id: carrierComponent
        Item {
            property alias shiftX: shift.x
            transform: Translate { id: shift }
        }
    }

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

        function test_squareSurfaceRimWithoutBlur() {
            const pane = createTemporaryObject(surfaceComponent, root)
            pane.Glass.blurRadius = 0
            const image = frame()
            const x = pane.x + pane.width / 2
            const fill = image.red(x, pane.y + pane.height / 2)
            verify(image.red(x, pane.y) > fill + 5, "zero blur still leaves an inner rim")
        }

        function test_cropFollowsTranslatedAncestor_data() {
            return [{ tag: "text", component: textComponent }, { tag: "surface", component: surfaceComponent }]
        }

        function test_cropFollowsTranslatedAncestor(row) {
            const carrier = createTemporaryObject(carrierComponent, root, { x: 20, y: 18 })
            const glass = createTemporaryObject(row.component, carrier, {
                x: 30, y: 25, width: 112, height: 48, backdrop: scene
            })
            glass.Glass.adaptiveMode = Glass.Off
            const sample = findChild(glass, "glassBackdropSample") as ShaderEffectSource
            verify(sample !== null)
            compare(sample.sourceItem, scene)
            const initial = Qt.rect(42, 35, 128, 64)
            tryCompare(sample, "sourceRect", initial)
            carrier.shiftX = 9
            tryCompare(sample, "sourceRect", Qt.rect(51, 35, initial.width, initial.height))
            carrier.shiftX = 0
            tryCompare(sample, "sourceRect", initial)
            carrier.y += 13
            tryCompare(sample, "sourceRect", Qt.rect(42, 48, initial.width, initial.height))
            glass.backdrop = null
            compare(sample.sourceItem, null)
            compare(sample.sourceRect, Qt.rect(0, 0, 0, 0))
            verify(!sample.live)
        }

        function test_rotatingMasksShareOneHalo() {
            const wheels = createTemporaryObject(wheelsComponent, root, { secondVisible: false })
            const lone = frame()
            const right = wheels.x + 68
            const left = wheels.x + 28
            const middleY = wheels.y + 48
            verify(lone.red(right, middleY) > 128)
            verify(lone.red(right, middleY + 7) < 128, "the halo extends below the first mark")

            wheels.secondAngle = 180
            wheels.secondVisible = true
            // Coincident opaque marks still cast the shadow of a single alpha
            // silhouette, not two dark halos stacked on top of one another.
            compare(PixelProbe.maxDiff(lone, frame(), Qt.rect(right - 9, middleY - 9, 18, 22)), 0)

            wheels.minuteAngle = 90
            wheels.secondAngle = 0
            const moved = frame()
            compare(moved.red(right, middleY), 128)
            verify(moved.red(left, middleY) > 128)
            verify(moved.red(wheels.x + 48, wheels.y + 68) > 128)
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
