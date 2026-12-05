// SPDX-FileCopyrightText: 2026 Alex Indigo
// SPDX-License-Identifier: LGPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import Qt.labs.folderlistmodel
import GlassPlayground
import "Backdrops.js" as Backdrops

Item {
    id: root

    readonly property string home: PlaygroundHost.env("HOME")
    readonly property string cachePath: (PlaygroundHost.env("XDG_CACHE_HOME")
        || home + "/.cache") + "/aerial-lock/managed-v1"
    readonly property var titles: Backdrops.cacheTitles(PlaygroundHost.readTextFile(cachePath + "/committed.json"))
    readonly property var videos: Backdrops.fileEntries(cached, "video", titles)
    readonly property var wallpapers: Backdrops.wallpaperEntries(PlaygroundHost.findImages(PlaygroundHost.backdropDirs))
    readonly property var pictures: selectedFolder ? Backdrops.fileEntries(images, "image", null) : []
    readonly property var entries: Backdrops.uniqueEntries(videos.concat(wallpapers, pictures, Backdrops.scenes))
    property string selectedKey: Backdrops.scenes[0].key
    readonly property int currentIndex: Math.max(0, entries.findIndex(entry => entry.key === selectedKey))
    readonly property var current: entries[currentIndex]
    property url selectedFolder

    function step(delta: int): void {
        selectedKey = entries[Backdrops.cycle(currentIndex, delta, entries.length)].key
    }

    function chooseFirstImage(): void {
        if (pictures.length)
            selectedKey = pictures[0].key
    }

    function openFolder(folder: url): void {
        if (selectedFolder === folder)
            chooseFirstImage()
        else
            selectedFolder = folder
    }

    FolderListModel {
        id: cached
        folder: Backdrops.fileUrl(root.cachePath + "/objects")
        nameFilters: ["*.media"]
        showDirs: false
    }

    FolderListModel {
        id: images
        folder: root.selectedFolder
        nameFilters: Backdrops.imageFilters(["avif", "bmp", "gif", "heic", "jpeg", "jpg", "jxl", "png", "svg", "tif", "tiff", "webp"])
        showDirs: false
        onStatusChanged: if (status === FolderListModel.Ready) root.chooseFirstImage()
    }
}
