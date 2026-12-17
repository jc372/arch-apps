// The app's only link to the system: it runs bin/jigs and shows what it prints. Nothing is installed here.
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
    // jigs status --json: which catalog is in use and what its last update changed, plus "seen" once dismissed.
    Q_PROPERTY(QVariantMap catalog READ catalog NOTIFY catalogChanged)
public:
    explicit Backend(QObject *parent = nullptr);
    QVariantList items() const { return m_items; }
    bool loading() const { return m_loading; }
    bool running() const { return m_run != nullptr; }
    QString log() const { return m_log; }
    int exitCode() const { return m_exitCode; }
    QString tool() const { return m_tool; }
    QVariantMap catalog() const { return m_catalog; }

    Q_INVOKABLE void refresh();
    // What ACTION would run for these items, as jigs plan prints it. Blocking, but quick: it changes nothing.
    Q_INVOKABLE QString plan(const QString &action, const QStringList &ids);
    // The item's catalog file, exactly as it will run.
    Q_INVOKABLE QString source(const QString &id);
    // Do it: the root part asks for your password through pkexec.
    Q_INVOKABLE void start(const QString &action, const QStringList &ids, bool allowThirdParty = false);
    // What the last catalog update changed in an item, as a diff.
    Q_INVOKABLE QString diff(const QString &id);
    // Hides the "catalog updated" message until the next update.
    Q_INVOKABLE void dismissCatalogNews();

signals:
    void itemsChanged();
    void loadingChanged();
    void runningChanged();
    void logChanged();
    void catalogChanged();
    void finished(bool ok);

private:
    QString capture(const QStringList &args);
    QString m_tool;
    void readCatalog();
    QVariantList m_items;
    QVariantMap m_catalog;
    bool m_loading = false;
    QProcess *m_run = nullptr;
    QString m_log;
    int m_exitCode = 0;
};
