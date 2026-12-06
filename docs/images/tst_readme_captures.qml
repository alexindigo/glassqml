// SPDX-FileCopyrightText: 2026 Alex Indigo
// SPDX-License-Identifier: LGPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtTest
import GlassQml

Item {
    id: root
    width: 800
    height: 400

    component TidalScenery: Image {
        source: "tidal-contours.svg"
        fillMode: Image.PreserveAspectCrop
        sourceSize: Qt.size(1600, 800)
    }

    component TideCard: GlassSurface {
        implicitWidth: 244
        implicitHeight: entries.implicitHeight + 42
        radius: 22
        Glass.blurRadius: 24
        Glass.adaptiveMode: Glass.Off
        Glass.tintColor: "#102541"
        Glass.tintOpacity: 0.48
        Glass.edgeOpacity: 0.42

        ColumnLayout {
            id: entries
            anchors.fill: parent
            anchors.margins: 21
            spacing: 11

            Text {
                text: "Tide table"
                color: "#ffffff"
                font.pixelSize: 25
                font.weight: Font.DemiBold
            }
            Text {
                text: "North inlet"
                color: "#eef8fc"
                font.pixelSize: 12
            }
            Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: "#65e6f1fa" }
            RowLayout {
                Layout.fillWidth: true
                Text { text: "Low tide"; color: "white"; font.pixelSize: 13; Layout.fillWidth: true }
                Text { text: "10:26"; color: "white"; font.pixelSize: 13; font.weight: Font.DemiBold }
            }
            RowLayout {
                Layout.fillWidth: true
                Text { text: "High tide"; color: "white"; font.pixelSize: 13; Layout.fillWidth: true }
                Text { text: "16:48"; color: "white"; font.pixelSize: 13; font.weight: Font.DemiBold }
            }
        }
    }

    Item {
        id: hero
        anchors.fill: parent
        TidalScenery { id: seascape; anchors.fill: parent }

        RowLayout {
            anchors.centerIn: parent
            spacing: 76

            ColumnLayout {
                spacing: 0
                GlassText {
                    id: clock
                    Layout.alignment: Qt.AlignHCenter
                    backdrop: seascape
                    text: "09:41"
                    font.family: "DejaVu Sans"
                    font.pixelSize: 110
                    font.weight: Font.DemiBold
                    font.letterSpacing: -6
                    Glass.blurRadius: 14
                    Glass.tintOpacity: 0.42
                    Glass.edgeOpacity: 0.66
                }
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "Friday, December 4"
                    color: "#f6f8ff"
                    font.pixelSize: 14
                    font.letterSpacing: 0.65
                }
            }

            TideCard { id: card; backdrop: seascape }
        }
    }

    Item {
        id: surface
        width: 480
        height: 246
        visible: false
        TidalScenery { id: cardScenery; anchors.fill: parent }
        TideCard { id: surfaceCard; anchors.centerIn: parent; backdrop: cardScenery }
    }

    Item {
        id: adaptive
        width: 480
        height: 180
        visible: false

        component ShadowExample: Item {
            id: sample
            required property string caption
            required property bool shadow
            readonly property alias sceneryStatus: artwork.status
            readonly property alias glassActive: example.materialActive
            implicitWidth: 240
            implicitHeight: 180

            Rectangle {
                id: brightScenery
                anchors.fill: parent
                color: "#fff5ea"
                clip: true

                // Repeat the same artwork behind both samples, lightened so
                // it activates the shadow on highlights and contour bands.
                TidalScenery { id: artwork; anchors.fill: parent; opacity: 0.24 }
            }

            ColumnLayout {
                anchors.centerIn: parent
                spacing: 3
                GlassText {
                    id: example
                    Layout.alignment: Qt.AlignHCenter
                    backdrop: brightScenery
                    text: "09:41"
                    font.family: "DejaVu Sans"
                    font.pixelSize: 60
                    font.letterSpacing: -3
                    Glass.adaptiveMode: sample.shadow ? Glass.Shadow : Glass.Off
                    Glass.adaptiveShadowStrength: 0.9
                    Glass.shadowRadius: 6
                }
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: sample.caption
                    color: "#26344e"
                    font.pixelSize: 13
                }
            }
        }

        RowLayout {
            anchors.fill: parent
            spacing: 0
            ShadowExample { id: withoutShadow; caption: "Adaptation off"; shadow: false }
            ShadowExample { id: withShadow; caption: "Adaptive shadow"; shadow: true }
        }
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            height: parent.height
            width: 1
            color: "#377e6a59"
        }
    }

    TestCase {
        name: "ReadmeCaptures"
        when: windowShown

        function saveFrame(scene: Item, name: string) {
            root.Window.window.update()
            verify(waitForRendering(scene))
            const image = grabImage(scene)
            compare(image.width, scene.width * 2)
            compare(image.height, scene.height * 2)
            const path = Qt.resolvedUrl(name + ".png").toString().replace("file://", "")
            image.save(path)
        }

        function test_capture() {
            verify(root.GraphicsInfo.shaderType === GraphicsInfo.RhiShader)
            compare(clock.backdropStatus, Glass.Ready)
            compare(card.backdropStatus, Glass.Ready)
            verify(clock.materialActive && card.materialActive)
            tryCompare(seascape, "status", Image.Ready)
            saveFrame(hero, "hero")

            hero.visible = false
            surface.visible = true
            tryCompare(cardScenery, "status", Image.Ready)
            verify(surfaceCard.materialActive)
            saveFrame(surface, "surface")

            surface.visible = false
            adaptive.visible = true
            tryCompare(withoutShadow, "sceneryStatus", Image.Ready)
            tryCompare(withShadow, "sceneryStatus", Image.Ready)
            verify(withoutShadow.glassActive && withShadow.glassActive)
            saveFrame(adaptive, "adaptive-shadow")
        }
    }
}
