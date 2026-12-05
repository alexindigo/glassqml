// SPDX-FileCopyrightText: 2026 Alex Indigo
// SPDX-License-Identifier: LGPL-3.0-or-later
#include "glass.h"

#include "glasslogic.h"

#include <QMetaEnum>
#include <QPointer>
#include <QQuickItem>
#include <QQuickWindow>

namespace {

constexpr size_t index(Glass::Param param) {
    return static_cast<size_t>(param);
}
constexpr auto paramCount = index(Glass::Param::Count);

void ensureWindowStyle(QQuickWindow *window) {
    // Qt walks from an item to its own window and from a window to its
    // transient parent. Instantiate the intermediate link when needed.
    if (window)
        qmlAttachedPropertiesObject<Glass>(window);
}

QVariant appliedValue(Glass::Param param, QVariant input) {
    if (param == Glass::Param::AdaptiveMode) {
        if (input.metaType() == QMetaType::fromType<QString>()) {
            const auto mode = GlassLogic::adaptiveModeFromName(input.toString());
            return mode ? QVariant::fromValue(*mode) : QVariant();
        }
        bool ok = false;
        const auto mode = input.toInt(&ok);
        if (ok && input == mode && QMetaEnum::fromType<Glass::AdaptiveMode>().valueToKey(mode))
            return QVariant::fromValue(static_cast<Glass::AdaptiveMode>(mode));
        return {};
    }
    return input.convert(glassDefault(param).metaType()) ? input : QVariant();
}

} // namespace

QVariant glassDefault(Glass::Param param) {
    switch (param) {
#define GLASS_DEFAULT(Type, Title, name, Default)                                                  \
    case Glass::Param::Title:                                                                      \
        return QVariant::fromValue<Type>(Default);
        GLASS_PARAMETERS(GLASS_DEFAULT)
#undef GLASS_DEFAULT
    case Glass::Param::Count:
        break;
    }
    return {};
}

const char *glassParamName(Glass::Param param) {
    switch (param) {
#define GLASS_NAME(Type, Title, name, Default)                                                     \
    case Glass::Param::Title:                                                                      \
        return #name;
        GLASS_PARAMETERS(GLASS_NAME)
#undef GLASS_NAME
    case Glass::Param::Count:
        break;
    }
    return nullptr;
}

Glass::Glass(QObject *parent) : QQuickAttachedPropertyPropagator(parent) {
    for (size_t i = 0; i < ParamCount; ++i)
        m_values[i] = glassDefault(static_cast<Param>(i));
    if (auto *item = qobject_cast<QQuickItem *>(parent)) {
        ensureWindowStyle(item->window());
        connect(item, &QQuickItem::windowChanged, this, ensureWindowStyle);
    } else if (auto *window = qobject_cast<QQuickWindow *>(parent)) {
        ensureWindowStyle(qobject_cast<QQuickWindow *>(window->transientParent()));
    }
    initialize();
}

Glass *Glass::qmlAttachedProperties(QObject *object) {
    return new Glass(object);
}

void Glass::attachedParentChange(QQuickAttachedPropertyPropagator *newParent,
                                 QQuickAttachedPropertyPropagator *) {
    auto *parent = static_cast<Glass *>(newParent);
    for (size_t i = 0; i < ParamCount; ++i) {
        const auto param = static_cast<Param>(i);
        inheritValue(param, parent ? parent->value(param) : glassDefault(param));
    }
}

QVariant Glass::value(Param param) const {
    return m_values[index(param)];
}

void Glass::setValue(Param param, const QVariant &v) {
    m_explicit.set(index(param));
    updateValue(param, v);
}

void Glass::resetValue(Param param) {
    m_explicit.reset(index(param));
    auto *parent = static_cast<Glass *>(attachedParent());
    inheritValue(param, parent ? parent->value(param) : glassDefault(param));
}

void Glass::inheritValue(Param param, const QVariant &v) {
    if (!m_explicit.test(index(param)))
        updateValue(param, v);
}

void Glass::updateValue(Param param, const QVariant &v) {
    auto &stored = m_values[index(param)];
    if (stored == v)
        return;
    stored = v;

    // An inheriting child's signal handler can delete or reparent another child.
    QList<QPointer<Glass>> children;
    for (auto *child : attachedChildren())
        children.append(static_cast<Glass *>(child));
    for (const auto &child : children) {
        if (child && child->attachedParent() == this)
            child->inheritValue(param, stored);
    }
    emitChanged(param);
}

void Glass::emitChanged(Param param) {
    switch (param) {
#define GLASS_EMIT(Type, Title, name, Default)                                                     \
    case Param::Title:                                                                             \
        emit name##Changed();                                                                      \
        break;
        GLASS_PARAMETERS(GLASS_EMIT)
#undef GLASS_EMIT
    case Param::Count:
        break;
    }
    emit materialChanged();
}

#define GLASS_IMPLEMENT(Type, Title, name, Default)                                                \
    Type Glass::name() const {                                                                     \
        return value(Param::Title).value<Type>();                                                  \
    }                                                                                              \
    void Glass::set##Title(Type v) {                                                               \
        setValue(Param::Title, QVariant::fromValue(v));                                            \
    }                                                                                              \
    void Glass::reset##Title() {                                                                   \
        resetValue(Param::Title);                                                                  \
    }
GLASS_PARAMETERS(GLASS_IMPLEMENT)
#undef GLASS_IMPLEMENT
#undef GLASS_PARAMETERS

QColor Glass::tint() const {
    return GlassLogic::tint(tintColor(), tintOpacity(), tintShade());
}

QColor Glass::edgeTint() const {
    return GlassLogic::edgeTint(edgeColor(), edgeOpacity());
}

QVector4D Glass::adaptiveWeights() const {
    return GlassLogic::adaptationWeights(adaptiveMode(),
                                         {adaptiveEdgeStrength(), adaptiveShadowStrength(),
                                          adaptiveVibrancyStrength(), adaptiveEdgeShadowStrength(),
                                          adaptiveDarkenStrength()});
}

QColor Glass::resolvedFallbackColor() const {
    const auto fallback = fallbackColor();
    return fallback.isValid() ? fallback : tint();
}

QVariantMap Glass::values() const {
    QVariantMap result;
    for (size_t i = 0; i < ParamCount; ++i) {
        const auto param = static_cast<Param>(i);
        result.insert(QLatin1String(glassParamName(param)), value(param));
    }
    result.insert(QLatin1String(glassParamName(Param::AdaptiveMode)),
                  GlassLogic::adaptiveModeName(adaptiveMode()));
    return result;
}

QStringList Glass::apply(const QVariantMap &values) {
    QStringList unknown;
    for (auto it = values.cbegin(); it != values.cend(); ++it) {
        auto param = Param::Count;
        for (size_t i = 0; i < paramCount; ++i) {
            const auto candidate = static_cast<Param>(i);
            if (it.key() == QLatin1String(glassParamName(candidate))) {
                param = candidate;
                break;
            }
        }
        if (param == Param::Count) {
            unknown.append(it.key());
        } else {
            const auto v = appliedValue(param, it.value());
            if (v.isValid())
                setValue(param, v);
        }
    }
    if (!unknown.isEmpty())
        qWarning().noquote() << "Glass.apply: unknown parameters:"
                             << unknown.join(QStringLiteral(", "));
    return unknown;
}
