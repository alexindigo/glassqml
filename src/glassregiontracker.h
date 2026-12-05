// SPDX-FileCopyrightText: 2026 Alex Indigo
// SPDX-License-Identifier: LGPL-3.0-or-later
#pragma once

#include "glass.h"

#include <QPointer>
#include <QQmlParserStatus>
#include <QQuickItem>

// Internal: not public API.
class GlassRegionTracker : public QObject, public QQmlParserStatus {
    Q_OBJECT
    QML_ELEMENT
    Q_INTERFACES(QQmlParserStatus)
    Q_PROPERTY(QQuickItem *item READ item WRITE setItem NOTIFY itemChanged FINAL)
    Q_PROPERTY(QQuickItem *backdrop READ backdrop WRITE setBackdrop NOTIFY backdropChanged FINAL)
    Q_PROPERTY(QRectF region READ region WRITE setRegion NOTIFY regionChanged FINAL)
    Q_PROPERTY(QRectF sourceRect READ sourceRect NOTIFY sourceRectChanged FINAL)
    Q_PROPERTY(QVector4D uvRect READ uvRect NOTIFY uvRectChanged FINAL)
    Q_PROPERTY(int status READ status NOTIFY statusChanged FINAL)

public:
    using QObject::QObject;

    QQuickItem *item() const;
    void setItem(QQuickItem *item);
    QQuickItem *backdrop() const;
    void setBackdrop(QQuickItem *backdrop);
    QRectF region() const;
    void setRegion(const QRectF &region);
    QRectF sourceRect() const;
    QVector4D uvRect() const;
    int status() const;

    void classBegin() override;
    void componentComplete() override;

signals:
    void itemChanged();
    void backdropChanged();
    void regionChanged();
    void sourceRectChanged();
    void uvRectChanged();
    void statusChanged();

private:
    void recompute();
    void attachToWindow(QQuickWindow *window);
    void itemWindowChanged(QQuickWindow *window);
    void itemDestroyed();
    void backdropDestroyed();

    QPointer<QQuickItem> m_item;
    QPointer<QQuickItem> m_backdrop;
    QMetaObject::Connection m_frame;
    QMetaObject::Connection m_itemWindow;
    QMetaObject::Connection m_itemDestroyed;
    QMetaObject::Connection m_backdropWindow;
    QMetaObject::Connection m_backdropDestroyed;
    QRectF m_region;
    QRectF m_sourceRect;
    QVector4D m_uvRect{0, 0, 1, 1};
    Glass::BackdropStatus m_status = Glass::NoBackdrop;
    bool m_warnedRecursive = false;
    bool m_complete = true;
};
