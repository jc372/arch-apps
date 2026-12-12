#include "backend.h"
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickWindow>
#include <QTimer>
#include <cstdio>

int main(int argc, char *argv[]) {
    QGuiApplication app(argc, argv);
    app.setApplicationName("arch-apps");
    app.setApplicationDisplayName("Apps & Helpers");
    app.setDesktopFileName("io.github.jc372.arch-apps");
    Backend backend;
    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty("backend", &backend);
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
