// SPDX-FileCopyrightText: 2026 Alex Indigo
// SPDX-License-Identifier: LGPL-3.0-or-later
#include "playgroundhost.h"

#include <QClipboard>
#include <QDirIterator>
#include <QFile>
#include <QGuiApplication>
#include <QSet>
#include <QTextStream>

#include <algorithm>
#include <cstdio>

QStringList PlaygroundHost::backdropDirs() const {
    const auto dirs = qApp->property("backdropDirs").toStringList();
    if (!dirs.isEmpty())
        return dirs;
    const auto home = QDir::homePath();
    return {home + "/Documents/wallpapers", home + "/Documents/atmosphera/wallpapers"};
}

QString PlaygroundHost::env(const QString &name) const {
    return qEnvironmentVariable(name.toLocal8Bit().constData());
}

QString PlaygroundHost::readTextFile(const QString &path) const {
    QFile file(path);
    return file.open(QIODevice::ReadOnly | QIODevice::Text) ? QString::fromUtf8(file.readAll())
                                                            : QString();
}

QStringList PlaygroundHost::findImages(const QStringList &dirs) const {
    const QSet<QString> extensions{"jpg", "jpeg", "png", "webp"};
    QStringList paths;
    for (const auto &dir : dirs) {
        QDirIterator it(QDir(dir).absolutePath(), QDir::Files | QDir::Hidden | QDir::NoSymLinks,
                        QDirIterator::Subdirectories);
        while (it.hasNext()) {
            it.next();
            if (extensions.contains(it.fileInfo().suffix().toLower()))
                paths.append(it.filePath());
        }
    }
    paths.removeDuplicates();
    std::sort(paths.begin(), paths.end());
    return paths;
}

void PlaygroundHost::copyText(const QString &text) const {
    QGuiApplication::clipboard()->setText(text);
    QTextStream(stdout) << text << Qt::endl;
}
