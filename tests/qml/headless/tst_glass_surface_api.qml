// SPDX-FileCopyrightText: 2026 Alex Indigo
// SPDX-License-Identifier: LGPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import QtTest
import GlassQml
import "../native/PixelProbe.js" as PixelProbe

Item {
    id: root

    Component {
        id: surfaceComponent
        GlassSurface {
            width: 100
            height: 80
            radius: 12
            Item { objectName: "surfaceContent" }
        }
    }
    Component { id: maskComponent; Rectangle { x: 3; y: 9 } }

    TestCase {
        name: "GlassSurfaceApi"

        function test_cornerRadius_data() {
            return [{ tag: "default", radius: -1, expected: 12 },
                { tag: "square", radius: 0, expected: 0 },
                { tag: "override", radius: 16, expected: 16 }]
        }

        function test_cornerRadius(row) {
            const surface = createTemporaryObject(surfaceComponent, root)
            compare(surface.cornerRadius(row.radius), row.expected)
        }

        function test_maskAdoption() {
            const surface = createTemporaryObject(surfaceComponent, root)
            const a = createTemporaryObject(maskComponent, root)
            const b = createTemporaryObject(maskComponent, root)
            const stock = findChild(surface, "glassSurfaceMask")
            surface.maskItem = a
            compare(a.parent, stock.parent)
            compare(a.x, 0)
            compare(a.y, 0)
            compare(a.width, 100)
            compare(a.height, 80)
            verify(!stock.visible)
            surface.width = 120
            compare(a.width, 120)
            surface.maskItem = b
            compare(a.parent, null)
            compare(b.parent, stock.parent)
            surface.height = 90
            compare(b.height, 90)
            compare(a.height, 80)
            surface.maskItem = null
            compare(b.parent, null)
            verify(stock.visible)
        }

        function test_contentAndSoftwareFallback() {
            const surface = createTemporaryObject(surfaceComponent, root)
            const content = findChild(surface, "surfaceContent")
            compare(content.parent, surface.contentItem)
            surface.Glass.fallbackColor = "yellow"
            verify(!surface.materialActive)
            const mask = findChild(surface, "glassSurfaceMask") as Rectangle
            compare(mask.color, surface.Glass.resolvedFallbackColor)
            compare(mask.border.width, 1)
            compare(mask.border.color, surface.Glass.edgeTint)
            surface.Glass.frosted = false
            compare(mask.border.width, 0)
        }

        function test_expectedFill() {
            fuzzyCompare(PixelProbe.expectedFill(0), 70.44375, 0.00001)
            fuzzyCompare(PixelProbe.expectedFill(128), 166.44375, 0.00001)
            compare(PixelProbe.expectedFill(255), 255)
        }
    }
}
