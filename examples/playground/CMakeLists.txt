# SPDX-FileCopyrightText: 2026 Alex Indigo
# SPDX-License-Identifier: LGPL-3.0-or-later
qt_add_executable(glassqml-playground main.cpp playgroundhost.h playgroundhost.cpp)
qt_add_qml_module(glassqml-playground
    URI GlassPlayground VERSION 1.0
    OUTPUT_DIRECTORY ${PROJECT_BINARY_DIR}/GlassPlayground
    IMPORT_PATH ${PROJECT_BINARY_DIR}
    QML_FILES qml/Main.qml qml/Backdrop.qml qml/BackdropLibrary.qml qml/Scenery.qml
        qml/Backdrops.js qml/Values.js
    RESOURCES qml/chevron.svg)
add_dependencies(glassqml-playground glassqmlplugin)
target_link_libraries(glassqml-playground PRIVATE Qt6::Quick Qt6::QuickControls2)
target_compile_definitions(glassqml-playground PRIVATE
    GLASSQML_BUILD_IMPORT_PATH="${PROJECT_BINARY_DIR}")

if(BUILD_TEST_MODE)
    add_executable(tst_playgroundhost tests/tst_playgroundhost.cpp playgroundhost.cpp playgroundhost.h)
    target_include_directories(tst_playgroundhost PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})
    target_link_libraries(tst_playgroundhost PRIVATE Qt6::Quick Qt6::Test)
    add_test(NAME tst_playgroundhost COMMAND tst_playgroundhost)
    add_test(NAME tst_playground_qml COMMAND $<TARGET_FILE:Qt6::qmltestrunner>
        -import ${PROJECT_BINARY_DIR} -input ${CMAKE_CURRENT_SOURCE_DIR}/tests)
    set_tests_properties(tst_playgroundhost tst_playground_qml PROPERTIES LABELS headless
        FAIL_REGULAR_EXPRESSION "QWARN|SKIP[ ]+:")
endif()
