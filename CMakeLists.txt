# SPDX-FileCopyrightText: 2026 Alex Indigo
# SPDX-License-Identifier: LGPL-3.0-or-later
cmake_minimum_required(VERSION 3.21)
project(glassqml VERSION 0.1.0
    DESCRIPTION "Frosted-glass text and surfaces for Qt Quick"
    LANGUAGES CXX)
set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)
set(CMAKE_EXPORT_COMPILE_COMMANDS ON)
find_package(Qt6 6.8 REQUIRED COMPONENTS Core Gui Qml Quick QuickControls2 ShaderTools)
qt_standard_project_setup(REQUIRES 6.8)
include(GNUInstallDirs)
option(BUILD_TEST_MODE "Build and register tests" OFF)
option(GLASSQML_BUILD_PLAYGROUND "Build the glass playground example" OFF)
set(GLASSQML_QML_INSTALL_DIR "${CMAKE_INSTALL_LIBDIR}/qt6/qml" CACHE PATH "QML import root")
