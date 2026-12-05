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
set(GLASSQML_QML_INSTALL_DIR "${CMAKE_INSTALL_LIBDIR}/qt6/qml" CACHE STRING "QML import root")

qt_add_library(glassqml STATIC)
set_target_properties(glassqml PROPERTIES POSITION_INDEPENDENT_CODE ON)
# Qt otherwise derives a static plugin from the static backing target.
add_library(glassqmlplugin MODULE)
set_source_files_properties(qml/GlassLayer.qml qml/GlassBlurPass.qml PROPERTIES QT_QML_INTERNAL_TYPE TRUE)
qt_add_qml_module(glassqml
    URI GlassQml
    VERSION 1.0
    OUTPUT_DIRECTORY ${CMAKE_CURRENT_BINARY_DIR}/GlassQml
    PLUGIN_TARGET glassqmlplugin
    NO_PLUGIN_OPTIONAL
    SOURCES
        src/glass.h src/glass.cpp
        src/glasslogic.h src/glasslogic.cpp
        src/glasslogicsingleton.h src/glasslogicsingleton.cpp
        src/glassregiontracker.h src/glassregiontracker.cpp
    QML_FILES qml/GlassLayer.qml qml/GlassBlurPass.qml qml/GlassBackdrop.qml
        qml/GlassMask.qml qml/GlassText.qml qml/GlassSurface.qml
)
qt_add_shaders(glassqml glassqml_shaders
    PREFIX "/qt/qml/GlassQml"
    FILES shaders/glass-blur.frag shaders/glass-material.frag)
target_include_directories(glassqml PUBLIC $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/src>)
target_link_libraries(glassqml PUBLIC Qt6::Core Qt6::Gui Qt6::Qml Qt6::Quick Qt6::QuickControls2)

install(TARGETS glassqmlplugin
    LIBRARY DESTINATION ${GLASSQML_QML_INSTALL_DIR}/GlassQml
    RUNTIME DESTINATION ${GLASSQML_QML_INSTALL_DIR}/GlassQml)
install(FILES ${CMAKE_CURRENT_BINARY_DIR}/GlassQml/qmldir
              ${CMAKE_CURRENT_BINARY_DIR}/GlassQml/glassqml.qmltypes
    DESTINATION ${GLASSQML_QML_INSTALL_DIR}/GlassQml)
install(FILES LICENSE LICENSE-GPL README.md DESTINATION ${CMAKE_INSTALL_DATADIR}/licenses/glassqml)

if(BUILD_TEST_MODE)
    find_package(Qt6 REQUIRED COMPONENTS Test QuickTest)
    enable_testing()
    add_executable(tst_glasslogic tests/tst_glasslogic.cpp)
    target_link_libraries(tst_glasslogic PRIVATE glassqml Qt6::Test)
    add_test(NAME tst_glasslogic COMMAND tst_glasslogic)
    set_tests_properties(tst_glasslogic PROPERTIES LABELS headless
        FAIL_REGULAR_EXPRESSION "QWARN|SKIP[ ]+:")
    add_test(NAME tst_qml_headless COMMAND $<TARGET_FILE:Qt6::qmltestrunner>
        -import ${CMAKE_CURRENT_BINARY_DIR} -input ${CMAKE_CURRENT_SOURCE_DIR}/tests/qml/headless)
    set_tests_properties(tst_qml_headless PROPERTIES LABELS headless
        FAIL_REGULAR_EXPRESSION "QWARN|SKIP[ ]+:")
    add_test(NAME tst_qml_native COMMAND $<TARGET_FILE:Qt6::qmltestrunner>
        -import ${CMAKE_CURRENT_BINARY_DIR} -input ${CMAKE_CURRENT_SOURCE_DIR}/tests/qml/native)
    set_tests_properties(tst_qml_native PROPERTIES LABELS native
        FAIL_REGULAR_EXPRESSION "QWARN|SKIP[ ]+:")
    add_test(NAME tst_installed COMMAND bash ${CMAKE_CURRENT_SOURCE_DIR}/tests/install-check.sh
        ${CMAKE_CURRENT_BINARY_DIR} ${CMAKE_CURRENT_SOURCE_DIR}
        $<TARGET_FILE:Qt6::qmltestrunner> ${GLASSQML_QML_INSTALL_DIR} ${CMAKE_INSTALL_DATADIR}
        $<TARGET_FILE_NAME:glassqmlplugin>)
    set_tests_properties(tst_installed PROPERTIES LABELS installed RUN_SERIAL TRUE
        FAIL_REGULAR_EXPRESSION "QWARN|SKIP[ ]+:")
endif()

if(GLASSQML_BUILD_PLAYGROUND)
    add_subdirectory(examples/playground)
endif()
