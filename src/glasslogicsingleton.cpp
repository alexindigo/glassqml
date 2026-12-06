// SPDX-FileCopyrightText: 2026 Alex Indigo
// SPDX-License-Identifier: LGPL-3.0-or-later
#include "glasslogicsingleton.h"

QVector2D GlassLogicSingleton::edgeSampleStep(qreal edgeWidth, qreal w, qreal h) const {
    return GlassLogic::edgeSampleStep(edgeWidth, QSizeF(w, h));
}

QVector2D GlassLogicSingleton::shadowOffsetUv(int offsetY, qreal cropHeight) const {
    return GlassLogic::shadowOffsetUv(offsetY, cropHeight);
}

QVariantMap GlassLogicSingleton::gates(const QVariantMap &in) const {
    const auto out = GlassLogic::gates(
        {in.value(QStringLiteral("frosted")).toBool(),
         static_cast<Glass::BackdropStatus>(in.value(QStringLiteral("status")).toInt()),
         in.value(QStringLiteral("sharedBackdrop")).toBool(),
         in.value(QStringLiteral("blurRadius")).toInt(),
         in.value(QStringLiteral("edgeOpacity")).toDouble(),
         in.value(QStringLiteral("edgeWidth")).toDouble(),
         in.value(QStringLiteral("dropShadow")).toBool(),
         in.value(QStringLiteral("shadowOpacity")).toDouble(),
         static_cast<Glass::AdaptiveMode>(in.value(QStringLiteral("mode")).toInt()),
         in.value(QStringLiteral("weights")).value<QVector4D>(),
         in.value(QStringLiteral("shadowRadius")).toInt(),
         in.value(QStringLiteral("shadowOffsetY")).toInt(),
         in.value(QStringLiteral("softwareRenderer")).toBool()});
    return {{QStringLiteral("sampleBackdrop"), out.sampleBackdrop},
            {QStringLiteral("blurActive"), out.blurActive},
            {QStringLiteral("dropShadowActive"), out.dropShadowActive},
            {QStringLiteral("materialActive"), out.materialActive},
            {QStringLiteral("shadowActive"), out.shadowActive},
            {QStringLiteral("padding"), out.padding},
            {QStringLiteral("renderPadding"), out.renderPadding}};
}

QRectF GlassLogicSingleton::effectiveRegion(const QRectF &region, const QSizeF &sourceSize) const {
    return GlassLogic::effectiveRegion(region, sourceSize);
}

QSize GlassLogicSingleton::textureSize(const QSizeF &logical, qreal dpr, qreal scale) const {
    return GlassLogic::textureSize(logical, dpr, scale);
}

QString GlassLogicSingleton::adaptiveModeName(int mode) const {
    return GlassLogic::adaptiveModeName(static_cast<Glass::AdaptiveMode>(mode));
}

int GlassLogicSingleton::adaptiveModeFromName(const QString &name) const {
    const auto mode = GlassLogic::adaptiveModeFromName(name);
    return mode ? static_cast<int>(*mode) : -1;
}
