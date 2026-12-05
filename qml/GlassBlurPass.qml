// SPDX-FileCopyrightText: 2026 Alex Indigo
// SPDX-License-Identifier: LGPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick

ShaderEffectSource {
    id: blur
    required property Item source
    required property vector2d extentUv
    required property bool active

    anchors.fill: parent
    visible: false
    // Keep the provider stable when modes change; release unused textures.
    sourceItem: blur.active ? pass : null

    ShaderEffect {
        id: pass
        anchors.fill: parent
        property Item source: blur.source
        property vector2d extentUv: blur.extentUv
        fragmentShader: "qrc:/qt/qml/GlassQml/shaders/glass-blur.frag.qsb"
    }
}
