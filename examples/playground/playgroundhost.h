// SPDX-FileCopyrightText: 2026 Alex Indigo
// SPDX-License-Identifier: LGPL-3.0-or-later
#pragma once

#include <QObject>
#include <QStringList>
#include <QtQml/qqmlregistration.h>

class PlaygroundHost : public QObject {
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON
    Q_PROPERTY(QStringList backdropDirs READ backdropDirs CONSTANT FINAL)

public:
    using QObject::QObject;

    QStringList backdropDirs() const;
    Q_INVOKABLE QString env(const QString &name) const;
    Q_INVOKABLE QString readTextFile(const QString &path) const;
    Q_INVOKABLE QStringList findImages(const QStringList &dirs) const;
    Q_INVOKABLE void copyText(const QString &text) const;
};
