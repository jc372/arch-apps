#include "backend.h"
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QQuickWindow>
#include <QStandardPaths>
#include <QTimer>
#include <cstdio>

int main(int argc, char *argv[]) {
    QGuiApplication app(argc, argv);
    app.setApplicationName("arch-apps");
    app.setApplicationDisplayName("Apps & Helpers");
    app.setDesktopFileName("io.github.jc372.arch-apps");
    // --welcome: started at login by /etc/xdg/autostart. Opens once, the first time; after that it does nothing.
    const bool welcome = app.arguments().contains("--welcome");
    if (welcome) {
        const QString marker = QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation)
            + "/arch-apps/welcome-shown";
        if (QFileInfo::exists(marker)) return 0;
        QDir().mkpath(QFileInfo(marker).path());
        QFile file(marker);
        if (file.open(QIODevice::WriteOnly)) file.write("Apps & Helpers opened at the first login; delete this to see it again.\n");
    }
    Backend backend;
    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty("backend", &backend);
    engine.rootContext()->setContextProperty("welcome", welcome);
    engine.loadFromModule("ArchApps", "Main");
    if (engine.rootObjects().isEmpty()) return 1;
    // For development: ARCH_APPS_SCREENSHOT=file.png saves the window once the catalog has loaded, then quits.
    // ARCH_APPS_SCREENSHOT_CATEGORY picks the category shown first.
    const QString shot = qEnvironmentVariable("ARCH_APPS_SCREENSHOT");
    if (!shot.isEmpty()) {
        auto *window = qobject_cast<QQuickWindow *>(engine.rootObjects().first());
        if (qEnvironmentVariableIsSet("ARCH_APPS_SCREENSHOT_CATEGORY"))
            window->setProperty("category", qEnvironmentVariable("ARCH_APPS_SCREENSHOT_CATEGORY"));
        // ARCH_APPS_SCREENSHOT_REVIEW=install:a,b opens the review of those changes first.
        const QString review = qEnvironmentVariable("ARCH_APPS_SCREENSHOT_REVIEW");
        QObject::connect(&backend, &Backend::itemsChanged, window, [window, shot, review] {
            if (!review.isEmpty()) {
                QVariantMap choices;
                for (const QString &id : review.section(':', 1).split(',')) choices[id] = review.section(':', 0, 0);
                window->setProperty("choices", choices);
                QMetaObject::invokeMethod(window, "review");
            }
            QTimer::singleShot(800, window, [window, shot] {
                std::fprintf(stderr, "screenshot %s: %s\n", qPrintable(shot), window->grabWindow().save(shot) ? "saved" : "failed");
                QCoreApplication::quit();
            });
        });
    }
    backend.refresh();
    return app.exec();
}
