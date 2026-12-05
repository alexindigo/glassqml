// SPDX-FileCopyrightText: 2026 Alex Indigo
// SPDX-License-Identifier: LGPL-3.0-or-later
#include <QCommandLineParser>
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QVariant>

int main(int argc, char *argv[]) {
    QGuiApplication app(argc, argv);
    QCoreApplication::setApplicationName("glassqml-playground");
    QCommandLineParser parser;
    parser.setApplicationDescription("Frosted text and surface material playground");
    parser.addHelpOption();
    const QCommandLineOption backdrops("backdrop-dir",
                                       "Search DIR for wallpaper images (repeatable).", "DIR");
    parser.addOption(backdrops);
    parser.process(app);
    app.setProperty("backdropDirs", parser.values(backdrops));

    QQmlApplicationEngine engine;
    engine.addImportPath(QStringLiteral(GLASSQML_BUILD_IMPORT_PATH));
    QObject::connect(
        &engine, &QQmlApplicationEngine::objectCreationFailed, &app,
        [] { QCoreApplication::exit(1); }, Qt::QueuedConnection);
    engine.loadFromModule("GlassPlayground", "Main");
    return app.exec();
}
