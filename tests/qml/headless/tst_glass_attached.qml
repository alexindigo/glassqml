// SPDX-FileCopyrightText: 2026 Alex Indigo
// SPDX-License-Identifier: LGPL-3.0-or-later
import QtQuick
import QtQuick.Controls
import QtTest
import GlassQml

TestCase {
    id: testCase
    name: "GlassAttached"

    Component { id: plain; Item {} }

    Component {
        id: tree
        Item {
            id: root
            property alias child: child
            property alias grandchild: grandchild
            property alias sibling: sibling
            Glass.tintOpacity: 0.31

            Item {
                id: child
                Item { id: grandchild }
            }
            Item { id: sibling }
        }
    }

    Component {
        id: windows
        ApplicationWindow {
            id: application
            width: 120
            height: 120
            visible: true
            Glass.tintOpacity: 0.71
            property alias popup: popup
            property alias popupChild: popupChild
            property alias childWindow: childWindow
            property alias windowContent: windowContent

            Popup {
                id: popup
                popupType: Popup.Item
                contentItem: Item { id: popupChild }
            }

            Window {
                id: childWindow
                Item { id: windowContent }
            }
        }
    }

    function test_defaults_data() {
        const defaults = [
            ["frosted", true], ["tintColor", Qt.rgba(1, 1, 1, 1)], ["tintOpacity", 0.25],
            ["tintShade", 1.0], ["fallbackColor", "#000000"], ["blurRadius", 8],
            ["saturationLift", 0.12], ["brightnessLift", 0.035], ["edgeColor", Qt.rgba(1, 1, 1, 1)],
            ["edgeOpacity", 0.40], ["edgeWidth", 1.0], ["adaptiveMode", Glass.Shadow],
            ["adaptivePivot", 0.55], ["adaptiveEdgeStrength", 0.65], ["adaptiveShadowStrength", 0.60],
            ["adaptiveVibrancyStrength", 0.60], ["adaptiveEdgeShadowStrength", 0.62],
            ["adaptiveDarkenStrength", 0.55], ["dropShadow", false], ["shadowRadius", 12],
            ["shadowOffsetY", 0], ["shadowOpacity", 0.60]
        ];
        return defaults.map(([key, expected]) => ({tag: key, key: key, expected: expected}));
    }

    function test_defaults(row) {
        const item = createTemporaryObject(plain, null);
        // QML exposes an invalid QColor as a black string; C++ also checks validity.
        compare(row.key === "fallbackColor" ? String(item.Glass.fallbackColor) : item.Glass[row.key], row.expected);
    }

    function test_inheritanceOverrideAndReset() {
        const item = createTemporaryObject(tree, null);
        // The grandchild attaches before its parent; inserting the parent's
        // attached object must not interrupt propagation.
        compare(item.grandchild.Glass.tintOpacity, 0.31);
        compare(item.child.Glass.tintOpacity, 0.31);
        compare(item.sibling.Glass.tintOpacity, 0.31);
        item.Glass.tintOpacity = 0.45;
        compare(item.child.Glass.tintOpacity, 0.45);
        compare(item.grandchild.Glass.tintOpacity, 0.45);
        item.child.Glass.tintOpacity = 0.45; // Explicit even though it equals the inherited value.
        item.Glass.tintOpacity = 0.5;
        compare(item.sibling.Glass.tintOpacity, 0.5);
        compare(item.child.Glass.tintOpacity, 0.45);
        compare(item.grandchild.Glass.tintOpacity, 0.45);
        item.child.Glass.tintOpacity = undefined;
        compare(item.child.Glass.tintOpacity, 0.5);
        compare(item.grandchild.Glass.tintOpacity, 0.5);
    }

    function test_reparent() {
        const item = createTemporaryObject(tree, null);
        const other = createTemporaryObject(plain, null);
        other.Glass.tintOpacity = 0.9;
        compare(item.child.Glass.tintOpacity, 0.31);
        item.child.parent = other;
        compare(item.child.Glass.tintOpacity, 0.9);
        item.child.parent = null;
        compare(item.child.Glass.tintOpacity, 0.25);
    }

    function test_windows() {
        const app = createTemporaryObject(windows, null);
        app.popup.open();
        tryCompare(app.popup, "opened", true);
        compare(app.popup.Glass.tintOpacity, 0.71);
        compare(app.popupChild.Glass.tintOpacity, 0.71);
        compare(app.childWindow.transientParent, app);
        compare(app.windowContent.Glass.tintOpacity, 0.71);
        app.Glass.tintOpacity = 0.82;
        compare(app.popupChild.Glass.tintOpacity, 0.82);
        compare(app.windowContent.Glass.tintOpacity, 0.82);
        app.childWindow.transientParent = null;
        compare(app.windowContent.Glass.tintOpacity, 0.25);
        app.childWindow.transientParent = app;
        compare(app.windowContent.Glass.tintOpacity, 0.82);
    }

    function test_tint() {
        const item = createTemporaryObject(plain, null);
        const tint = item.Glass.tint;
        compare(tint, Qt.rgba(1, 1, 1, 0.25));
        compare(item.Glass.resolvedFallbackColor, tint);
        item.Glass.tintOpacity = 0.5;
        compare(item.Glass.resolvedFallbackColor, Qt.rgba(1, 1, 1, 0.5));
    }

    function test_applyAndRoundTrip() {
        const item = createTemporaryObject(plain, null);
        const other = createTemporaryObject(tree, null);
        compare(item.Glass.values().adaptiveMode, "Shadow");
        compare(Array.from(item.Glass.apply({adaptiveMode: "edge-shadow", tintColor: "#ff6600"})), []);
        compare(item.Glass.adaptiveMode, Glass.EdgeShadow);
        compare(item.Glass.tintColor, Qt.color("#ff6600"));
        const values = item.Glass.values();
        compare(Object.keys(values).length, test_defaults_data().length);
        compare(Array.from(other.child.Glass.apply(values)), []);
        compare(other.child.Glass.values(), values);
        other.Glass.tintOpacity = 0.9;
        compare(other.child.Glass.tintOpacity, 0.25); // apply() installed an override.
        compare(Array.from(item.Glass.apply({adaptiveMode: Glass.Vibrancy})), []);
        compare(item.Glass.adaptiveMode, Glass.Vibrancy);
        ignoreWarning("Glass.apply: unknown parameters: madeUp, notAProperty");
        compare(Array.from(item.Glass.apply({madeUp: 3, notAProperty: false})), ["madeUp", "notAProperty"]);
    }
}
