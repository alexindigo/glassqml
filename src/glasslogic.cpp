// SPDX-FileCopyrightText: 2026 Alex Indigo
// SPDX-License-Identifier: LGPL-3.0-or-later
#include "glasslogic.h"

#include <QQuickItem>
#include <QtMath>

#include <algorithm>
#include <cmath>

namespace GlassLogic {
namespace {

struct ModeName {
    Glass::AdaptiveMode mode;
    const char *name;
    const char *legacy;
};

constexpr ModeName modeNames[] = {
    {Glass::Off, "Off", "off"},
    {Glass::Edge, "Edge", "edge"},
    {Glass::Shadow, "Shadow", "shadow"},
    {Glass::Vibrancy, "Vibrancy", "vibrancy"},
    {Glass::EdgeShadow, "EdgeShadow", "edge-shadow"},
    {Glass::DarkenFill, "DarkenFill", "darken-fill"},
};

} // namespace

QColor withAlpha(const QColor &color, qreal alpha) {
    QColor adjusted = color;
    adjusted.setAlphaF(alpha);
    return adjusted;
}

QColor shadeTint(const QColor &color, qreal factor) {
    return color.darker(qRound(factor * 100));
}

QColor tint(const QColor &color, qreal opacity, qreal shade) {
    return shadeTint(withAlpha(color, opacity), shade);
}

QColor edgeTint(const QColor &color, qreal opacity) {
    return withAlpha(color, opacity);
}

QVector4D adaptationWeights(Glass::AdaptiveMode mode, const AdaptiveStrengths &s) {
    switch (mode) {
    case Glass::Edge:
        return QVector4D(s.edge, 0, 0, 0);
    case Glass::Shadow:
        return QVector4D(0, s.shadow, 0, 0);
    case Glass::Vibrancy:
        return QVector4D(0, 0, s.vibrancy, 0);
    case Glass::EdgeShadow:
        return QVector4D(0.8 * s.edgeShadow, 0.6 * s.edgeShadow, 0, 0);
    case Glass::DarkenFill:
        return QVector4D(0, 0, 0, s.darken);
    default:
        return {};
    }
}

bool shadowUsesLuma(Glass::AdaptiveMode mode) {
    return mode == Glass::Shadow || mode == Glass::EdgeShadow;
}

QVector2D edgeSampleStep(qreal edgeWidth, const QSizeF &crop) {
    if (crop.isEmpty())
        return {};
    return QVector2D(edgeWidth / crop.width(), edgeWidth / crop.height());
}

int rimPadding(qreal edgeWidth) {
    return edgeWidth > 0 ? int(std::ceil(edgeWidth)) + 1 : 0;
}

int shadowPadding(int shadowRadius, int shadowOffsetY, bool dropShadow) {
    return shadowRadius + (dropShadow ? std::abs(shadowOffsetY) : 0) + 1;
}

QVector2D shadowOffsetUv(int shadowOffsetY, qreal cropHeight) {
    return QVector2D(0, shadowOffsetY / std::max(qreal(1), cropHeight));
}

Gates gates(const GateInputs &in) {
    const bool ready = in.status == Glass::Ready;
    const bool luma = shadowUsesLuma(in.mode);
    const bool weightedShadow = ready && in.weights.y() > 0;
    const bool drop = in.dropShadow && in.shadowOpacity > 0;
    Gates out;
    out.sampleBackdrop =
        !in.sharedBackdrop && ready && (in.frosted || (drop && luma && weightedShadow));
    out.blurActive = !in.sharedBackdrop && in.frosted && ready && in.blurRadius > 0;
    out.dropShadowActive = drop && (!luma || weightedShadow);
    out.materialActive = !in.softwareRenderer &&
                         ((in.frosted && (ready || in.edgeOpacity > 0)) || out.dropShadowActive);
    out.shadowActive =
        out.materialActive && (in.dropShadow ? out.dropShadowActive : in.frosted && weightedShadow);
    out.padding = in.frosted ? in.blurRadius : 0;
    // Leave transparent texels outside the mask for the inner rim's samples,
    // including when neither blur nor shadow would otherwise pad the crop.
    const int rim =
        out.materialActive && in.frosted && in.edgeOpacity > 0 ? rimPadding(in.edgeWidth) : 0;
    out.renderPadding = std::max(
        {out.padding, rim,
         out.shadowActive ? shadowPadding(in.shadowRadius, in.shadowOffsetY, in.dropShadow) : 0});
    return out;
}

bool isDescendantOf(const QQuickItem *item, const QQuickItem *ancestor) {
    if (!ancestor)
        return false;
    for (; item; item = item->parentItem()) {
        if (item == ancestor)
            return true;
    }
    return false;
}

Glass::BackdropStatus backdropStatus(const QQuickItem *item, const QQuickItem *backdrop) {
    if (!backdrop)
        return Glass::NoBackdrop;
    if (isDescendantOf(item, backdrop))
        return Glass::Recursive;
    if (!item || !item->window())
        return Glass::Detached;
    return item->window() == backdrop->window() ? Glass::Ready : Glass::OtherWindow;
}

QRectF cropInBackdrop(const QQuickItem *crop, const QQuickItem *backdrop) {
    return crop->mapRectToItem(backdrop, QRectF(0, 0, crop->width(), crop->height()));
}

QRectF effectiveRegion(const QRectF &region, const QSizeF &sourceSize) {
    return region.isEmpty() ? QRectF(QPointF(), sourceSize) : region;
}

QVector4D uvRect(const QRectF &crop, const QRectF &region) {
    if (region.isEmpty())
        return QVector4D(0, 0, 1, 1);
    return QVector4D((crop.x() - region.x()) / region.width(),
                     (crop.y() - region.y()) / region.height(), crop.width() / region.width(),
                     crop.height() / region.height());
}

QSize textureSize(const QSizeF &logical, qreal devicePixelRatio, qreal scale) {
    if (scale == 1)
        return {};
    const qreal ratio = devicePixelRatio * scale;
    return QSize(std::max(1, qCeil(logical.width() * ratio)),
                 std::max(1, qCeil(logical.height() * ratio)));
}

QString adaptiveModeName(Glass::AdaptiveMode mode) {
    for (const auto &entry : modeNames) {
        if (mode == entry.mode)
            return QString::fromLatin1(entry.name);
    }
    return QStringLiteral("Off");
}

std::optional<Glass::AdaptiveMode> adaptiveModeFromName(const QString &name) {
    for (const auto &entry : modeNames) {
        if (name == QLatin1String(entry.name) || name == QLatin1String(entry.legacy))
            return entry.mode;
    }
    return std::nullopt;
}

} // namespace GlassLogic
