#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Alex Indigo
# SPDX-License-Identifier: LGPL-3.0-or-later
set -euo pipefail
export LC_ALL=C
build=$(realpath "${1:?build directory}")
sourceDir=$(realpath "${2:?source directory}")
runner=${3:-qmltestrunner}
qmlRoot=${4:-lib/qt6/qml}
dataRoot=${5:-share}
plugin=${6:-libglassqmlplugin.so}
if [[ $qmlRoot == /* || $dataRoot == /* ]]; then
    echo 'The installed-copy test requires install directories relative to the prefix.' >&2
    exit 2
fi

stage=$(mktemp -d "$build/stage.XXXXXX")
trap 'rm -rf "$stage"' EXIT
cmake --install "$build" --prefix "$stage"

module=$qmlRoot/GlassQml
licenses=$dataRoot/licenses/glassqml
diff -u <(printf '%s\n' "$module/"{qmldir,glassqml.qmltypes,"$plugin"} \
    "$licenses/"{LICENSE,LICENSE-GPL,README.md} | sort) \
    <(find "$stage" -type f -printf '%P\n' | sort)
grep -Fx 'plugin glassqmlplugin' "$stage/$module/qmldir"
grep -Fx 'typeinfo glassqml.qmltypes' "$stage/$module/qmldir"

# The consumer runs outside the build tree's import root, with no inherited
# QML import paths. The copied module must contain its own QML and shaders.
cd "$stage"
env -u QML_IMPORT_PATH -u QML2_IMPORT_PATH "$runner" \
    -import "$stage/$qmlRoot" -input "$sourceDir/tests/installed"
