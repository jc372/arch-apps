// The app's only link to the system: it runs bin/arch-apps and shows what it prints. Nothing is installed here.
#pragma once
#include <QObject>
#include <QProcess>
#include <QVariantList>

class Backend : public QObject {
    Q_OBJECT
    Q_PROPERTY(QVariantList items READ items NOTIFY itemsChanged)
    Q_PROPERTY(bool loading READ loading NOTIFY loadingChanged)
    Q_PROPERTY(bool running READ running NOTIFY runningChanged)
    Q_PROPERTY(QString log READ log NOTIFY logChanged)
    Q_PROPERTY(int exitCode READ exitCode NOTIFY runningChanged)
    Q_PROPERTY(QString tool READ tool CONSTANT)
public:
    explicit Backend(QObject *parent = nullptr);
    QVariantList items() const { return m_items; }
    bool loading() const { return m_loading; }
    bool running() const { return m_run != nullptr; }
    QString log() const { return m_log; }
    int exitCode() const { return m_exitCode; }
    QString tool() const { return m_tool; }

    Q_INVOKABLE void refresh();
    // What ACTION would run for these items, as arch-apps plan prints it. Blocking, but quick: it changes nothing.
    Q_INVOKABLE QString plan(const QString &action, const QStringList &ids);
    // The item's catalog file, exactly as it will run.
    Q_INVOKABLE QString source(const QString &id);
    // Do it: the root part asks for your password through pkexec.
    Q_INVOKABLE void start(const QString &action, const QStringList &ids);

signals:
    void itemsChanged();
    void loadingChanged();
    void runningChanged();
    void logChanged();
    void finished(bool ok);

private:
    QString capture(const QStringList &args);
    QString m_tool;
    QVariantList m_items;
    bool m_loading = false;
    QProcess *m_run = nullptr;
    QString m_log;
    int m_exitCode = 0;
};
