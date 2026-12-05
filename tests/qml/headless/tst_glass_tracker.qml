// SPDX-FileCopyrightText: 2026 Alex Indigo
// SPDX-License-Identifier: LGPL-3.0-or-later
import QtQuick
import QtTest
import GlassQml

Item {
    id: scene
    width: 200
    height: 180

    Component {
        id: fixture
        Item {
            property alias backdropItem: backdrop
            property alias ancestor: ancestor
            property alias crop: crop
            property alias tracker: tracker
            Rectangle { id: backdrop; width: 200; height: 180; color: "red" }
            Item {
                id: ancestor
                x: 6; y: 8
                Item {
                    x: 14; y: 12
                    width: 60; height: 60
                    scale: 2
                    transformOrigin: Item.TopLeft
                    Rectangle { id: crop; x: 10; y: 10; width: 20; height: 10; color: "blue" }
                }
            }
            GlassRegionTracker { id: tracker; item: crop }
        }
    }

    Component { id: empty; Item {} }
    Component { id: signalSpy; SignalSpy {} }

    TestCase {
        name: "GlassTracker"
        when: windowShown

        function test_status() {
            const f = createTemporaryObject(fixture, scene);
            compare(f.tracker.status, Glass.NoBackdrop);
            f.tracker.backdrop = f.backdropItem;
            compare(f.tracker.status, Glass.Ready);
            ignoreWarning("GlassQml: the backdrop contains this glass item; use a sibling backdrop (see README, Backdrop rules)");
            f.tracker.backdrop = f.ancestor;
            compare(f.tracker.status, Glass.Recursive);
            compare(f.tracker.sourceRect, Qt.rect(0, 0, 0, 0));
            compare(f.tracker.uvRect, Qt.vector4d(0, 0, 1, 1));
            f.tracker.backdrop = f.backdropItem;
            f.tracker.backdrop = f.ancestor; // Recurrence is not another warning.
            compare(f.tracker.status, Glass.Recursive);
            f.tracker.backdrop = f.backdropItem;
            f.tracker.item = createTemporaryObject(empty, null);
            compare(f.tracker.status, Glass.Detached);
        }

        function test_cropTracksAncestor() {
            const f = createTemporaryObject(fixture, scene);
            f.tracker.backdrop = f.backdropItem;
            f.tracker.region = Qt.rect(20, 20, 160, 80);
            compare(f.tracker.sourceRect, Qt.rect(40, 40, 40, 20));
            compare(f.tracker.uvRect, Qt.vector4d(0.125, 0.25, 0.25, 0.25));
            const spy = createTemporaryObject(signalSpy, null, {target: f.tracker, signalName: "sourceRectChanged"});
            verify(spy.valid);
            f.ancestor.x += 20;
            f.ancestor.y += 20;
            verify(waitForRendering(f.crop));
            compare(f.tracker.sourceRect, Qt.rect(60, 60, 40, 20));
            compare(f.tracker.uvRect, Qt.vector4d(0.25, 0.5, 0.25, 0.25));
            compare(spy.count, 1);
            f.tracker.region = Qt.rect(0, 0, 0, 0);
            compare(f.tracker.uvRect, Qt.vector4d(0, 0, 1, 1));
            compare(spy.count, 1);
        }
    }
}
