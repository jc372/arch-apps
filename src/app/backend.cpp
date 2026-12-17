#include "backend.h"
#include <QCoreApplication>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QStandardPaths>

// bin/jigs from the source tree when run from a build folder, otherwise the installed one.
static QString findTool() {
    const QString app = QCoreApplication::applicationDirPath();
    for (const QString &candidate : {app + "/../bin/jigs", app + "/../../bin/jigs", app + "/jigs"}) {
        if (QFileInfo(candidate).isExecutable() && QFileInfo(candidate).isFile())
            return QFileInfo(candidate).canonicalFilePath();
    }
    return QStandardPaths::findExecutable("jigs");
}

Backend::Backend(QObject *parent) : QObject(parent), m_tool(findTool()) {}

static QString seenFile() {
    return QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation) + "/arch-apps/catalog-seen";
}

void Backend::readCatalog() {
    m_catalog = QJsonDocument::fromJson(capture({"status", "--json"}).toUtf8()).object().toVariantMap();
    QFile seen(seenFile());
    m_catalog["seen"] = seen.open(QIODevice::ReadOnly) && QString::fromUtf8(seen.readAll()).trimmed() == m_catalog.value("tag").toString();
    emit catalogChanged();
}

void Backend::dismissCatalogNews() {
    QDir().mkpath(QFileInfo(seenFile()).path());
    QFile seen(seenFile());
    if (seen.open(QIODevice::WriteOnly)) seen.write(m_catalog.value("tag").toString().toUtf8() + "\n");
    m_catalog["seen"] = true;
    emit catalogChanged();
}

QString Backend::diff(const QString &id) { return capture({"diff", id}); }

void Backend::refresh() {
    if (m_loading) return;
    m_loading = true;
    emit loadingChanged();
    readCatalog();
    auto *process = new QProcess(this);
    connect(process, &QProcess::finished, this, [this, process] {
        const auto doc = QJsonDocument::fromJson(process->readAllStandardOutput());
        m_items = doc.array().toVariantList();
        process->deleteLater();
        m_loading = false;
        emit itemsChanged();
        emit loadingChanged();
    });
    connect(process, &QProcess::errorOccurred, this, [this, process](QProcess::ProcessError error) {
        if (error != QProcess::FailedToStart) return;
        qWarning("jigs: couldn't start %s: %s", qPrintable(m_tool), qPrintable(process->errorString()));
        process->deleteLater();
        m_loading = false;
        emit loadingChanged();
    });
    process->start(m_tool, {"list", "--json"});
}

QString Backend::capture(const QStringList &args) {
    QProcess process;
    process.setProcessChannelMode(QProcess::MergedChannels);
    process.start(m_tool, args);
    process.waitForFinished(30000);
    return QString::fromUtf8(process.readAll());
}

QString Backend::plan(const QString &action, const QStringList &ids) {
    return capture(QStringList{"plan", action} + ids);
}

QString Backend::source(const QString &id) { return capture({"show", id}); }

void Backend::start(const QString &action, const QStringList &ids, bool allowThirdParty) {
    if (m_run) return;
    m_log.clear();
    m_exitCode = 0;
    m_run = new QProcess(this);
    m_run->setProcessChannelMode(QProcess::MergedChannels);
    auto env = QProcessEnvironment::systemEnvironment();
    env.insert("JIGS_ROOT", "pkexec");
    m_run->setProcessEnvironment(env);
    connect(m_run, &QProcess::readyRead, this, [this] {
        m_log += QString::fromUtf8(m_run->readAll());
        emit logChanged();
    });
    connect(m_run, &QProcess::finished, this, [this](int code, QProcess::ExitStatus status) {
        m_log += QString::fromUtf8(m_run->readAll());
        m_exitCode = status == QProcess::NormalExit ? code : -1;
        m_run->deleteLater();
        m_run = nullptr;
        emit logChanged();
        emit runningChanged();
        emit finished(m_exitCode == 0);
        refresh();
    });
    // Set only when you ticked the box in the review.
    m_run->start(m_tool, QStringList{action} + ids + (allowThirdParty ? QStringList{"--allow-third-party"} : QStringList{}));
    emit runningChanged();
}
