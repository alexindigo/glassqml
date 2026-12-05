// SPDX-FileCopyrightText: 2026 Alex Indigo
// SPDX-License-Identifier: LGPL-3.0-or-later
#pragma once

#include <QObject>

class Glass : public QObject {
    Q_OBJECT

public:
    enum AdaptiveMode : int { Off, Edge, Shadow, Vibrancy, EdgeShadow, DarkenFill };
    Q_ENUM(AdaptiveMode)
    enum BackdropStatus : int { NoBackdrop, Ready, Recursive, OtherWindow, Detached };
    Q_ENUM(BackdropStatus)
};
