// SPDX-FileCopyrightText: 2026 Alex Indigo
// SPDX-License-Identifier: LGPL-3.0-or-later
#include "playgroundhost.h"

#include <QClipboard>
#include <QDir>
#include <QFile>
#include <QGuiApplication>
#include <QTemporaryDir>
#include <QtTest>

class PlaygroundHostTest : public QObject {
    Q_OBJECT

private slots:
    void environmentAndDirectories() {
        qputenv("GLASSQML_TEST_ENV", "scene");
        QCOMPARE(host.env("GLASSQML_TEST_ENV"), "scene");
        qunsetenv("GLASSQML_TEST_ENV");
        QVERIFY(host.env("GLASSQML_TEST_ENV").isEmpty());
        QCOMPARE(host.backdropDirs(),
                 (QStringList{QDir::homePath() + "/Documents/wallpapers",
                              QDir::homePath() + "/Documents/atmosphera/wallpapers"}));
        const QStringList dirs{"picked", "another"};
        qApp->setProperty("backdropDirs", dirs);
        QCOMPARE(host.backdropDirs(), dirs);
        qApp->setProperty("backdropDirs", {});
    }

    void readAndFindFiles() {
        const auto tmp = qEnvironmentVariable("TMPDIR");
        QVERIFY(!tmp.isEmpty());
        QTemporaryDir tree(tmp + "/playground.XXXXXX");
        QVERIFY(tree.isValid());
        QDir dir(tree.path());
        QVERIFY(dir.mkpath("images/nested"));
        QVERIFY(dir.mkpath("outside"));
        for (const auto *name : {"images/nested/01.JPG", "images/Soft # Sky.png", "images/z.JpEg",
                                 "images/.hidden.webp", "images/readme.txt", "outside/a.png"}) {
            QFile file(dir.filePath(name));
            QVERIFY(file.open(QIODevice::WriteOnly));
            QCOMPARE(file.write("contents\n"), 9);
        }
        QVERIFY(QFile::link(dir.filePath("images"), dir.filePath("selected")));
        QVERIFY(QFile::link(dir.filePath("outside"), dir.filePath("images/linked-directory")));
        QVERIFY(QFile::link(dir.filePath("outside/a.png"), dir.filePath("images/linked-file.png")));
        const auto root = dir.filePath("selected");
        QCOMPARE(host.findImages({root, dir.filePath("missing"), root}),
                 (QStringList{root + "/.hidden.webp", root + "/Soft # Sky.png",
                              root + "/nested/01.JPG", root + "/z.JpEg"}));
        QCOMPARE(host.readTextFile(root + "/readme.txt"), "contents\n");
        QVERIFY(host.readTextFile(root + "/missing").isEmpty());
    }

    void clipboard() {
        host.copyText("Glass.frosted: true\nGlass.adaptiveMode: Glass.Shadow");
        QCOMPARE(QGuiApplication::clipboard()->text(),
                 "Glass.frosted: true\nGlass.adaptiveMode: Glass.Shadow");
    }

private:
    const PlaygroundHost host;
};

QTEST_MAIN(PlaygroundHostTest)
#include "tst_playgroundhost.moc"
