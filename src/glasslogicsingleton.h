// SPDX-FileCopyrightText: 2026 Alex Indigo
// SPDX-License-Identifier: LGPL-3.0-or-later
#pragma once

#include "glasslogic.h"

#include <QVariantMap>
#include <QtQml/qqmlregistration.h>

// Internal: not public API.
class GlassLogicSingleton : public QObject {
    Q_OBJECT
    QML_NAMED_ELEMENT(GlassLogic)
    QML_SINGLETON

public:
    Q_INVOKABLE QVector2D edgeSampleStep(qreal edgeWidth, qreal w, qreal h) const;
    Q_INVOKABLE QVector2D shadowOffsetUv(int offsetY, qreal cropHeight) const;
    Q_INVOKABLE QVariantMap gates(const QVariantMap &inputs) const;
    Q_INVOKABLE QRectF effectiveRegion(const QRectF &region, const QSizeF &sourceSize) const;
    Q_INVOKABLE QSize textureSize(const QSizeF &logical, qreal dpr, qreal scale) const;
    Q_INVOKABLE QString adaptiveModeName(int mode) const;
    Q_INVOKABLE int adaptiveModeFromName(const QString &name) const;
};
