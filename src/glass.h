// SPDX-FileCopyrightText: 2026 Alex Indigo
// SPDX-License-Identifier: LGPL-3.0-or-later
#pragma once

#include <QColor>
#include <QQmlEngine>
#include <QQuickAttachedPropertyPropagator>
#include <QVariant>
#include <QVector4D>

#include <array>
#include <bitset>

#define GLASS_PARAMETERS(X)                                                                        \
    X(bool, Frosted, frosted, true)                                                                \
    X(QColor, TintColor, tintColor, QColor(Qt::white))                                             \
    X(qreal, TintOpacity, tintOpacity, 0.25)                                                       \
    X(qreal, TintShade, tintShade, 1.0)                                                            \
    X(QColor, FallbackColor, fallbackColor, QColor())                                              \
    X(int, BlurRadius, blurRadius, 8)                                                              \
    X(qreal, SaturationLift, saturationLift, 0.12)                                                 \
    X(qreal, BrightnessLift, brightnessLift, 0.035)                                                \
    X(QColor, EdgeColor, edgeColor, QColor(Qt::white))                                             \
    X(qreal, EdgeOpacity, edgeOpacity, 0.40)                                                       \
    X(qreal, EdgeWidth, edgeWidth, 1.0)                                                            \
    X(Glass::AdaptiveMode, AdaptiveMode, adaptiveMode, Glass::Shadow)                              \
    X(qreal, AdaptivePivot, adaptivePivot, 0.55)                                                   \
    X(qreal, AdaptiveEdgeStrength, adaptiveEdgeStrength, 0.65)                                     \
    X(qreal, AdaptiveShadowStrength, adaptiveShadowStrength, 0.60)                                 \
    X(qreal, AdaptiveVibrancyStrength, adaptiveVibrancyStrength, 0.60)                             \
    X(qreal, AdaptiveEdgeShadowStrength, adaptiveEdgeShadowStrength, 0.62)                         \
    X(qreal, AdaptiveDarkenStrength, adaptiveDarkenStrength, 0.55)                                 \
    X(bool, DropShadow, dropShadow, false)                                                         \
    X(int, ShadowRadius, shadowRadius, 12)                                                         \
    X(int, ShadowOffsetY, shadowOffsetY, 0)                                                        \
    X(qreal, ShadowOpacity, shadowOpacity, 0.60)

class Glass : public QQuickAttachedPropertyPropagator {
    Q_OBJECT
    QML_ELEMENT
    QML_ATTACHED(Glass)
    QML_UNCREATABLE("Glass is only available as an attached property.")

#define GLASS_PROPERTY(Type, Title, name, Default)                                                 \
    Q_PROPERTY(Type name READ name WRITE set##Title RESET reset##Title NOTIFY name##Changed FINAL)
    GLASS_PARAMETERS(GLASS_PROPERTY)
#undef GLASS_PROPERTY

    Q_PROPERTY(QColor tint READ tint NOTIFY materialChanged FINAL)
    Q_PROPERTY(QColor edgeTint READ edgeTint NOTIFY materialChanged FINAL)
    Q_PROPERTY(QVector4D adaptiveWeights READ adaptiveWeights NOTIFY materialChanged FINAL)
    Q_PROPERTY(QColor resolvedFallbackColor READ resolvedFallbackColor NOTIFY materialChanged FINAL)

public:
    enum AdaptiveMode : int { Off, Edge, Shadow, Vibrancy, EdgeShadow, DarkenFill };
    Q_ENUM(AdaptiveMode)
    enum BackdropStatus : int { NoBackdrop, Ready, Recursive, OtherWindow, Detached };
    Q_ENUM(BackdropStatus)

    enum class Param {
#define GLASS_PARAM(Type, Title, name, Default) Title,
        GLASS_PARAMETERS(GLASS_PARAM)
#undef GLASS_PARAM
            Count
    };

    explicit Glass(QObject *parent = nullptr);
    static Glass *qmlAttachedProperties(QObject *object);

#define GLASS_ACCESSORS(Type, Title, name, Default)                                                \
    Type name() const;                                                                             \
    void set##Title(Type v);                                                                       \
    void reset##Title();
    GLASS_PARAMETERS(GLASS_ACCESSORS)
#undef GLASS_ACCESSORS

    QColor tint() const;
    QColor edgeTint() const;
    QVector4D adaptiveWeights() const;
    QColor resolvedFallbackColor() const;

    Q_INVOKABLE QVariantMap values() const;
    Q_INVOKABLE QStringList apply(const QVariantMap &values);

signals:
#define GLASS_SIGNAL(Type, Title, name, Default) void name##Changed();
    GLASS_PARAMETERS(GLASS_SIGNAL)
#undef GLASS_SIGNAL
    void materialChanged();

protected:
    void attachedParentChange(QQuickAttachedPropertyPropagator *newParent,
                              QQuickAttachedPropertyPropagator *oldParent) override;

private:
    QVariant value(Param param) const;
    void setValue(Param param, const QVariant &v);
    void resetValue(Param param);
    void inheritValue(Param param, const QVariant &v);
    void updateValue(Param param, const QVariant &v);
    void emitChanged(Param param);

    static constexpr auto ParamCount = static_cast<size_t>(Param::Count);
    std::array<QVariant, ParamCount> m_values;
    std::bitset<ParamCount> m_explicit;
};

QVariant glassDefault(Glass::Param param);
const char *glassParamName(Glass::Param param);
