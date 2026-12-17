#include "backend.h"
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QIcon>
#include <QQuickWindow>
#include <QStandardPaths>
#include <QTimer>
#include <cstdio>

static QString jigsEnv(const char *name, const char *oldName) {
    return qEnvironmentVariableIsSet(name) ? qEnvironmentVariable(name) : qEnvironmentVariable(oldName);
}

int main(int argc, char *argv[]) {
    QGuiApplication app(argc, argv);
    app.setApplicationName("jigs");
    app.setApplicationDisplayName("Jigs");
    app.setDesktopFileName("com.thinhammer.jigs");
    app.setWindowIcon(QIcon::fromTheme("com.thinhammer.jigs", QIcon(":/com.thinhammer.jigs.svg")));
    // --welcome: started at login by /etc/xdg/autostart. Opens once, the first time; after that it does nothing.
    const bool welcome = app.arguments().contains("--welcome");
    if (welcome) {
        const QString config = QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation);
        const QString marker = config + "/jigs/welcome-shown";
        // The second path is where it was before the rename.
        if (QFileInfo::exists(marker) || QFileInfo::exists(config + "/arch-apps/welcome-shown")) return 0;
        QDir().mkpath(QFileInfo(marker).path());
        QFile file(marker);
        if (file.open(QIODevice::WriteOnly)) file.write("Jigs opened at the first login; delete this to see it again.\n");
    }
    Backend backend;
    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty("backend", &backend);
    engine.rootContext()->setContextProperty("welcome", welcome);
    engine.loadFromModule("Jigs", "Main");
    if (engine.rootObjects().isEmpty()) return 1;
    // For development: JIGS_SCREENSHOT=file.png saves the window once the catalog has loaded, then quits.
    // JIGS_SCREENSHOT_CATEGORY picks the category shown first.
    const QString shot = jigsEnv("JIGS_SCREENSHOT", "ARCH_APPS_SCREENSHOT");
    if (!shot.isEmpty()) {
        auto *window = qobject_cast<QQuickWindow *>(engine.rootObjects().first());
        if (qEnvironmentVariableIsSet("JIGS_SCREENSHOT_CATEGORY") || qEnvironmentVariableIsSet("ARCH_APPS_SCREENSHOT_CATEGORY"))
            window->setProperty("category", jigsEnv("JIGS_SCREENSHOT_CATEGORY", "ARCH_APPS_SCREENSHOT_CATEGORY"));
        // JIGS_SCREENSHOT_REVIEW=install:a,b opens the review of those changes first.
        const QString review = jigsEnv("JIGS_SCREENSHOT_REVIEW", "ARCH_APPS_SCREENSHOT_REVIEW");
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
