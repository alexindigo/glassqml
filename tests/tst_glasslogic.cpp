// SPDX-FileCopyrightText: 2026 Alex Indigo
// SPDX-License-Identifier: LGPL-3.0-or-later
#include "glasslogic.h"
#include "glasslogicsingleton.h"

#include <QQmlComponent>
#include <QQuickItem>
#include <QQuickWindow>
#include <QQmlEngine>
#include <QtTest>

#include <memory>

using namespace GlassLogic;

class TestGlassLogic : public QObject {
    Q_OBJECT

private slots:
    void glassDefaultMatchesProperty() {
        for (int i = 0; i < static_cast<int>(Glass::Param::Count); ++i) {
            const auto param = static_cast<Glass::Param>(i);
            const auto *name = glassParamName(param);
            QVERIFY(name);
            const auto property =
                Glass::staticMetaObject.property(Glass::staticMetaObject.indexOfProperty(name));
            QVERIFY2(property.isValid(), name);
            QCOMPARE(property.metaType(), glassDefault(param).metaType());
            QVERIFY(property.isWritable());
            QVERIFY(property.isResettable());
            QVERIFY(property.isFinal());
            QCOMPARE(property.notifySignal().name(), QByteArray(name) + "Changed");
        }
    }

    void applyTypedValues() {
        Glass glass;
        QCOMPARE(glass.values().value("fallbackColor").metaType(), QMetaType::fromType<QColor>());
        QVERIFY(!glass.fallbackColor().isValid());
        QCOMPARE(glass.resolvedFallbackColor(), glass.tint());
        QSignalSpy changed(&glass, &Glass::materialChanged);
        QVERIFY(glass.apply({{"fallbackColor", QColor(Qt::blue)}, {"adaptiveMode", Glass::Edge}})
                    .isEmpty());
        QCOMPARE(changed.count(), 2);
        QCOMPARE(glass.resolvedFallbackColor(), QColor(Qt::blue));
        QCOMPARE(glass.adaptiveMode(), Glass::Edge);
        QVERIFY(glass.apply({{"adaptiveMode", 1.2}}).isEmpty());
        QCOMPARE(changed.count(), 2);
        glass.resetFallbackColor();
        QCOMPARE(glass.resolvedFallbackColor(), glass.tint());
        QCOMPARE(changed.count(), 3);
    }

    void tintAndEdge() {
        const QColor pigment = QColor::fromRgbF(0.24, 0.48, 0.8, 0.9);
        const QColor alpha = QColor::fromRgbF(0.24, 0.48, 0.8, 0.25);
        QCOMPARE(withAlpha(pigment, 0.25), alpha);
        QCOMPARE(edgeTint(pigment, 0.25), alpha);
        const QColor white = QColor::fromRgbF(1, 1, 1, 0.25);
        QCOMPARE(shadeTint(white, 1.0), white);
        // Use a typed QML color, as in the original material bindings.
        QQmlEngine engine;
        QQmlComponent reference(&engine);
        reference.setData(R"qml(import QtQuick
            Item {
                required property color pigment
                readonly property color neutral: Qt.darker(pigment, 1.0)
                readonly property color shaded: Qt.darker(pigment, 1.4)
            })qml",
                          QUrl());
        const std::unique_ptr<QObject> rendered(
            reference.createWithInitialProperties({{"pigment", alpha}}));
        QVERIFY2(rendered, qPrintable(reference.errorString()));
        QCOMPARE(shadeTint(alpha, 1.0), rendered->property("neutral").value<QColor>());
        const QColor shaded = shadeTint(alpha, 1.40);
        QCOMPARE(shaded, alpha.darker(140));
        QCOMPARE(shaded, rendered->property("shaded").value<QColor>());
        QCOMPARE(tint(pigment, 0.25, 1.40), shaded);
        QVERIFY(qAbs(shaded.alphaF() - 0.25) < 0.00002);
        QVERIFY(qAbs(shaded.redF() / shaded.blueF() - alpha.redF() / alpha.blueF()) < 0.01);
        QVERIFY(qAbs(shaded.greenF() / shaded.blueF() - alpha.greenF() / alpha.blueF()) < 0.01);
    }

    void adaptationWeights_data() {
        QTest::addColumn<Glass::AdaptiveMode>("mode");
        QTest::addColumn<QVector4D>("expected");
        QTest::addColumn<bool>("luma");
        QTest::newRow("off") << Glass::Off << QVector4D() << false;
        QTest::newRow("edge") << Glass::Edge << QVector4D(0.4, 0, 0, 0) << false;
        QTest::newRow("shadow") << Glass::Shadow << QVector4D(0, 0.5, 0, 0) << true;
        QTest::newRow("vibrancy") << Glass::Vibrancy << QVector4D(0, 0, 0.7, 0) << false;
        QTest::newRow("combined") << Glass::EdgeShadow << QVector4D(0.48, 0.36, 0, 0) << true;
        QTest::newRow("darken fill") << Glass::DarkenFill << QVector4D(0, 0, 0, 0.9) << false;
        QTest::newRow("unknown") << static_cast<Glass::AdaptiveMode>(-1) << QVector4D() << false;
    }

    void adaptationWeights() {
        QFETCH(Glass::AdaptiveMode, mode);
        QFETCH(QVector4D, expected);
        QFETCH(bool, luma);
        QCOMPARE(GlassLogic::adaptationWeights(mode, {0.4, 0.5, 0.7, 0.6, 0.9}), expected);
        QCOMPARE(shadowUsesLuma(mode), luma);
    }

    void edgeSampleStep_data() {
        QTest::addColumn<QSizeF>("size");
        QTest::addColumn<QVector2D>("expected");
        QTest::newRow("non-square crop") << QSizeF(320, 160) << QVector2D(1.0 / 320, 1.0 / 160);
        QTest::newRow("resized crop") << QSizeF(160, 80) << QVector2D(1.0 / 160, 1.0 / 80);
        QTest::newRow("empty crop") << QSizeF(0, 0) << QVector2D();
        QTest::newRow("zero-height crop") << QSizeF(160, 0) << QVector2D();
    }

    void edgeSampleStep() {
        QFETCH(QSizeF, size);
        QFETCH(QVector2D, expected);
        QCOMPARE(GlassLogic::edgeSampleStep(1, size), expected);
        QCOMPARE(GlassLogicSingleton().edgeSampleStep(1, size.width(), size.height()), expected);
    }

    void rimGeometry() {
        QCOMPARE(rimPadding(1), 2);
        QCOMPARE(rimPadding(2.4), 4);
        QCOMPARE(rimPadding(0), 0);
        QCOMPARE(rimPadding(-1), 0);
    }

    void shadowGeometry() {
        QCOMPARE(shadowPadding(3, 2, true), 6);
        QCOMPARE(shadowPadding(3, -3, true), 7);
        QCOMPARE(shadowPadding(3, -3, false), 4);
        QCOMPARE(shadowOffsetUv(2, 8), QVector2D(0, 0.25));
        QCOMPARE(shadowOffsetUv(-3, 0), QVector2D(0, -3));
        QCOMPARE(GlassLogicSingleton().shadowOffsetUv(2, 8), QVector2D(0, 0.25));
    }

    void gates_data() {
        QTest::addColumn<GateInputs>("in");
        QTest::addColumn<Gates>("out");
        const GateInputs normal{true,
                                Glass::Ready,
                                false,
                                8,
                                0.4,
                                1,
                                false,
                                0.6,
                                Glass::Shadow,
                                QVector4D(0, 0.6, 0, 0),
                                12,
                                0,
                                false};
        QTest::newRow("adaptive halo") << normal << Gates{true, true, false, true, true, 8, 13};
        auto row = normal;
        row.dropShadow = true;
        row.shadowOffsetY = -3;
        QTest::newRow("adaptive drop shadow") << row << Gates{true, true, true, true, true, 8, 16};
        row.frosted = false;
        QTest::newRow("drop shadow samples without frost")
            << row << Gates{true, false, true, true, true, 0, 16};
        row.weights = {};
        QTest::newRow("disabled adaptive drop shadow")
            << row << Gates{false, false, false, false, false, 0, 0};
        row.mode = Glass::Off;
        QTest::newRow("plain drop shadow does not sample")
            << row << Gates{false, false, true, true, true, 0, 16};
        row = normal;
        row.status = Glass::NoBackdrop;
        QTest::newRow("backdropless edge") << row << Gates{false, false, false, true, false, 8, 8};
        row.edgeOpacity = 0;
        QTest::newRow("solid fallback") << row << Gates{false, false, false, false, false, 8, 8};
        row = normal;
        row.blurRadius = 0;
        QTest::newRow("zero blur") << row << Gates{true, false, false, true, true, 0, 13};
        row.mode = Glass::Off;
        row.weights = {};
        row.edgeWidth = 2.4;
        QTest::newRow("rim only") << row << Gates{true, false, false, true, false, 0, 4};
        row.edgeWidth = 0;
        QTest::newRow("zero width rim") << row << Gates{true, false, false, true, false, 0, 0};
        row.edgeWidth = 2.4;
        row.edgeOpacity = 0;
        QTest::newRow("transparent rim") << row << Gates{true, false, false, true, false, 0, 0};
        row = normal;
        row.softwareRenderer = true;
        QTest::newRow("software fallback") << row << Gates{true, true, false, false, false, 8, 8};
        row = normal;
        row.sharedBackdrop = true;
        QTest::newRow("shared halo") << row << Gates{false, false, false, true, true, 8, 13};
        row.status = Glass::OtherWindow;
        QTest::newRow("unusable shared backdrop")
            << row << Gates{false, false, false, true, false, 8, 8};
    }

    void gates() {
        QFETCH(GateInputs, in);
        QFETCH(Gates, out);
        const auto actual = GlassLogic::gates(in);
        QCOMPARE(actual.sampleBackdrop, out.sampleBackdrop);
        QCOMPARE(actual.blurActive, out.blurActive);
        QCOMPARE(actual.dropShadowActive, out.dropShadowActive);
        QCOMPARE(actual.materialActive, out.materialActive);
        QCOMPARE(actual.shadowActive, out.shadowActive);
        QCOMPARE(actual.padding, out.padding);
        QCOMPARE(actual.renderPadding, out.renderPadding);
        const QVariantMap mapped =
            GlassLogicSingleton().gates({{"frosted", in.frosted},
                                         {"status", in.status},
                                         {"sharedBackdrop", in.sharedBackdrop},
                                         {"blurRadius", in.blurRadius},
                                         {"edgeOpacity", in.edgeOpacity},
                                         {"edgeWidth", in.edgeWidth},
                                         {"dropShadow", in.dropShadow},
                                         {"shadowOpacity", in.shadowOpacity},
                                         {"mode", in.mode},
                                         {"weights", in.weights},
                                         {"shadowRadius", in.shadowRadius},
                                         {"shadowOffsetY", in.shadowOffsetY},
                                         {"softwareRenderer", in.softwareRenderer}});
        const QVariantMap expected = {
            {"sampleBackdrop", out.sampleBackdrop},     {"blurActive", out.blurActive},
            {"dropShadowActive", out.dropShadowActive}, {"materialActive", out.materialActive},
            {"shadowActive", out.shadowActive},         {"padding", out.padding},
            {"renderPadding", out.renderPadding}};
        QCOMPARE(mapped, expected);
    }

    void backdropStatus() {
        QQuickWindow one;
        QQuickWindow two;
        QQuickItem parent(one.contentItem());
        QQuickItem child(&parent);
        QQuickItem sibling(one.contentItem());
        QQuickItem unrelated(two.contentItem());
        QQuickItem detached;
        QVERIFY(isDescendantOf(&child, &child));
        QVERIFY(isDescendantOf(&child, &parent));
        QVERIFY(isDescendantOf(&child, one.contentItem()));
        QVERIFY(!isDescendantOf(&child, &sibling));
        QVERIFY(!isDescendantOf(nullptr, &parent));
        QVERIFY(!isDescendantOf(&child, nullptr));
        QCOMPARE(GlassLogic::backdropStatus(&child, nullptr), Glass::NoBackdrop);
        QCOMPARE(GlassLogic::backdropStatus(&child, &parent), Glass::Recursive);
        QCOMPARE(GlassLogic::backdropStatus(&child, &sibling), Glass::Ready);
        QCOMPARE(GlassLogic::backdropStatus(&child, &unrelated), Glass::OtherWindow);
        QCOMPARE(GlassLogic::backdropStatus(&detached, &parent), Glass::Detached);
    }

    void cropInBackdrop() {
        QQuickItem root;
        QQuickItem parent(&root);
        QQuickItem crop(&parent);
        QQuickItem backdrop(&root);
        parent.setTransformOrigin(QQuickItem::TopLeft);
        parent.setPosition(QPointF(20, 30));
        parent.setScale(2);
        crop.setPosition(QPointF(3, 8));
        crop.setSize(QSizeF(10, 6));
        backdrop.setPosition(QPointF(5, 7));
        QCOMPARE(GlassLogic::cropInBackdrop(&crop, &backdrop), QRectF(21, 39, 20, 12));
    }

    void regions() {
        const QRectF region(20, 30, 200, 80);
        const QSizeF source(350, 120);
        QCOMPARE(effectiveRegion(QRectF(), source), QRectF(0, 0, 350, 120));
        QCOMPARE(effectiveRegion(region, source), region);
        QCOMPARE(GlassLogicSingleton().effectiveRegion(region, source), region);
        QCOMPARE(uvRect(QRectF(70, 40, 100, 20), region), QVector4D(0.25, 0.125, 0.5, 0.25));
        QCOMPARE(uvRect(QRectF(70, 40, 100, 20), QRectF()), QVector4D(0, 0, 1, 1));
        QCOMPARE(textureSize(QSizeF(10, 10), 2, 1), QSize());
        QCOMPARE(textureSize(QSizeF(11, 13), 1, 0.5), QSize(6, 7));
        QCOMPARE(textureSize(QSizeF(11, 13), 2, 0.5), QSize(11, 13));
        QCOMPARE(textureSize(QSizeF(0, 0), 1, 0.25), QSize(1, 1));
        QCOMPARE(GlassLogicSingleton().textureSize(QSizeF(11, 13), 1, 0.5), QSize(6, 7));
    }

    void modes_data() {
        QTest::addColumn<Glass::AdaptiveMode>("mode");
        QTest::addColumn<QString>("name");
        QTest::addColumn<QString>("legacy");
        QTest::newRow("off") << Glass::Off << QString("Off") << QString("off");
        QTest::newRow("edge") << Glass::Edge << QString("Edge") << QString("edge");
        QTest::newRow("shadow") << Glass::Shadow << QString("Shadow") << QString("shadow");
        QTest::newRow("vibrancy") << Glass::Vibrancy << QString("Vibrancy") << QString("vibrancy");
        QTest::newRow("edge-shadow")
            << Glass::EdgeShadow << QString("EdgeShadow") << QString("edge-shadow");
        QTest::newRow("darken-fill")
            << Glass::DarkenFill << QString("DarkenFill") << QString("darken-fill");
    }

    void modes() {
        QFETCH(Glass::AdaptiveMode, mode);
        QFETCH(QString, name);
        QFETCH(QString, legacy);
        QCOMPARE(adaptiveModeName(mode), name);
        QVERIFY(adaptiveModeFromName(name) == mode);
        QVERIFY(adaptiveModeFromName(legacy) == mode);
        QCOMPARE(GlassLogicSingleton().adaptiveModeName(mode), name);
        QCOMPARE(GlassLogicSingleton().adaptiveModeFromName(legacy), int(mode));
    }

    void unknownMode() {
        QCOMPARE(adaptiveModeName(static_cast<Glass::AdaptiveMode>(-1)), QString("Off"));
        QVERIFY(!adaptiveModeFromName("invalid"));
        QCOMPARE(GlassLogicSingleton().adaptiveModeFromName("invalid"), -1);
    }
};

QTEST_MAIN(TestGlassLogic)
#include "tst_glasslogic.moc"
