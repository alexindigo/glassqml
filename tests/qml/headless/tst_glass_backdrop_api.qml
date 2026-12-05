// SPDX-FileCopyrightText: 2026 Alex Indigo
// SPDX-License-Identifier: LGPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import QtTest
import GlassQml

Item {
    id: root
    Glass.blurRadius: 14

    Rectangle { id: scene; width: 320; height: 200 }
    Component { id: backdropComponent; GlassBackdrop { source: scene } }

    TestCase {
        name: "GlassBackdropApi"

        function test_effectiveRegion() {
            const shared = createTemporaryObject(backdropComponent, root)
            compare(shared.effectiveRegion, Qt.rect(0, 0, 320, 200))
            scene.width = 400
            compare(shared.effectiveRegion, Qt.rect(0, 0, 400, 200))
            shared.region = Qt.rect(20, 30, 110, 90)
            compare(shared.effectiveRegion, Qt.rect(20, 30, 110, 90))
            compare(shared.width, 110)
            compare(shared.height, 90)
        }

        function test_sharedRadius() {
            const shared = createTemporaryObject(backdropComponent, root)
            compare(shared.blurRadius, 14)
            root.Glass.blurRadius = 16
            compare(shared.blurRadius, 16)
            shared.blurRadius = 6
            root.Glass.blurRadius = 4
            compare(shared.blurRadius, 6)
        }
    }
}
