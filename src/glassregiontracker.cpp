// SPDX-FileCopyrightText: 2026 Alex Indigo
// SPDX-License-Identifier: LGPL-3.0-or-later
#include "glassregiontracker.h"

#include "glasslogic.h"

#include <QQuickWindow>

namespace {

bool sameRect(const QRectF &a, const QRectF &b) {
    return qFuzzyCompare(a.x(), b.x()) && qFuzzyCompare(a.y(), b.y()) &&
           qFuzzyCompare(a.width(), b.width()) && qFuzzyCompare(a.height(), b.height());
}

} // namespace

QQuickItem *GlassRegionTracker::item() const {
    return m_item;
}

void GlassRegionTracker::setItem(QQuickItem *item) {
    if (m_item == item)
        return;
    disconnect(m_itemWindow);
    disconnect(m_itemDestroyed);
    m_item = item;
    if (item) {
        m_itemWindow =
            connect(item, &QQuickItem::windowChanged, this, &GlassRegionTracker::itemWindowChanged);
        m_itemDestroyed =
            connect(item, &QObject::destroyed, this, &GlassRegionTracker::itemDestroyed);
    }
    itemWindowChanged(item ? item->window() : nullptr);
    emit itemChanged();
}

QQuickItem *GlassRegionTracker::backdrop() const {
    return m_backdrop;
}

void GlassRegionTracker::setBackdrop(QQuickItem *backdrop) {
    if (m_backdrop == backdrop)
        return;
    disconnect(m_backdropWindow);
    disconnect(m_backdropDestroyed);
    m_backdrop = backdrop;
    if (backdrop) {
        m_backdropWindow =
            connect(backdrop, &QQuickItem::windowChanged, this, &GlassRegionTracker::recompute);
        m_backdropDestroyed =
            connect(backdrop, &QObject::destroyed, this, &GlassRegionTracker::backdropDestroyed);
    }
    recompute();
    emit backdropChanged();
}

QRectF GlassRegionTracker::region() const {
    return m_region;
}

void GlassRegionTracker::setRegion(const QRectF &region) {
    if (sameRect(m_region, region))
        return;
    m_region = region;
    recompute();
    emit regionChanged();
}

QRectF GlassRegionTracker::sourceRect() const {
    return m_sourceRect;
}
QVector4D GlassRegionTracker::uvRect() const {
    return m_uvRect;
}
int GlassRegionTracker::status() const {
    return m_status;
}

void GlassRegionTracker::classBegin() {
    m_complete = false;
}

void GlassRegionTracker::componentComplete() {
    m_complete = true;
    recompute();
}

void GlassRegionTracker::recompute() {
    if (!m_complete)
        return;

    const auto status = GlassLogic::backdropStatus(m_item, m_backdrop);
    const auto rect =
        status == Glass::Ready ? GlassLogic::cropInBackdrop(m_item, m_backdrop) : QRectF();
    const auto uv = GlassLogic::uvRect(rect, status == Glass::Ready ? m_region : QRectF());

    const bool statusChanged = status != m_status;
    const bool rectChanged = !sameRect(rect, m_sourceRect);
    const bool uvChanged = uv != m_uvRect;
    m_status = status;
    if (rectChanged)
        m_sourceRect = rect;
    if (uvChanged)
        m_uvRect = uv;

    if (status == Glass::Recursive && !m_warnedRecursive) {
        m_warnedRecursive = true;
        qWarning("GlassQml: the backdrop contains this glass item; use a sibling backdrop (see "
                 "README, Backdrop rules)");
    }
    if (statusChanged)
        emit this->statusChanged();
    if (rectChanged)
        emit sourceRectChanged();
    if (uvChanged)
        emit uvRectChanged();
}

void GlassRegionTracker::attachToWindow(QQuickWindow *window) {
    disconnect(m_frame);
    if (window)
        m_frame =
            connect(window, &QQuickWindow::afterAnimating, this, &GlassRegionTracker::recompute);
}

void GlassRegionTracker::itemWindowChanged(QQuickWindow *window) {
    attachToWindow(window);
    recompute();
}

void GlassRegionTracker::itemDestroyed() {
    itemWindowChanged(nullptr);
    emit itemChanged();
}

void GlassRegionTracker::backdropDestroyed() {
    recompute();
    emit backdropChanged();
}
