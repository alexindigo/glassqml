// SPDX-FileCopyrightText: 2026 Alex Indigo
// SPDX-License-Identifier: LGPL-3.0-or-later
#pragma once

#include "glass.h"

#include <QColor>
#include <QRectF>
#include <QVector2D>
#include <QVector4D>

#include <optional>

class QQuickItem;

namespace GlassLogic {

struct AdaptiveStrengths {
    qreal edge;
    qreal shadow;
    qreal vibrancy;
    qreal edgeShadow;
    qreal darken;
};

struct GateInputs {
    bool frosted;
    Glass::BackdropStatus status;
    bool sharedBackdrop;
    int blurRadius;
    qreal edgeOpacity;
    qreal edgeWidth;
    bool dropShadow;
    qreal shadowOpacity;
    Glass::AdaptiveMode mode;
    QVector4D weights;
    int shadowRadius;
    int shadowOffsetY;
    bool softwareRenderer;
};

struct Gates {
    bool sampleBackdrop;
    bool blurActive;
    bool dropShadowActive;
    bool materialActive;
    bool shadowActive;
    int padding;
    int renderPadding;
};

QColor withAlpha(const QColor &color, qreal alpha);
QColor shadeTint(const QColor &color, qreal factor);
QColor tint(const QColor &color, qreal opacity, qreal shade);
QColor edgeTint(const QColor &color, qreal opacity);
QVector4D adaptationWeights(Glass::AdaptiveMode mode, const AdaptiveStrengths &strengths);
bool shadowUsesLuma(Glass::AdaptiveMode mode);
QVector2D edgeSampleStep(qreal edgeWidth, const QSizeF &crop);
int rimPadding(qreal edgeWidth);
int shadowPadding(int shadowRadius, int shadowOffsetY, bool dropShadow);
QVector2D shadowOffsetUv(int shadowOffsetY, qreal cropHeight);
Gates gates(const GateInputs &in);
bool isDescendantOf(const QQuickItem *item, const QQuickItem *ancestor);
Glass::BackdropStatus backdropStatus(const QQuickItem *item, const QQuickItem *backdrop);
QRectF cropInBackdrop(const QQuickItem *crop, const QQuickItem *backdrop);
QRectF effectiveRegion(const QRectF &region, const QSizeF &sourceSize);
QVector4D uvRect(const QRectF &cropInSource, const QRectF &region);
QSize textureSize(const QSizeF &logical, qreal devicePixelRatio, qreal scale);
QString adaptiveModeName(Glass::AdaptiveMode mode);
std::optional<Glass::AdaptiveMode> adaptiveModeFromName(const QString &name);

} // namespace GlassLogic
