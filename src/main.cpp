#include "Backend.h"
#include "Diagnostics.h"
#include "ThemeSettings.h"
#include <QQmlContext>
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQuickStyle>
#include <QQuickWindow>
#include <QTimer>
#include <QSysInfo>
#include <QSettings>
#include <cstring>

int main(int argc, char *argv[])
{
    QCoreApplication::setApplicationName("fancy.ai");
    QCoreApplication::setOrganizationName("fancy.ai");
    bool chooseDatabase = false;
    bool smokeTest = false;
    bool componentGallery = false;
    bool alignmentDebug = false;
    for (int i = 1; i < argc; ++i) {
        if (std::strcmp(argv[i], "--debug") == 0) {
            qputenv("QT_DEBUG_PLUGINS", "1");
            qputenv("QSG_INFO", "1");
        } else if (std::strcmp(argv[i], "--choose-database") == 0) {
            chooseDatabase = true;
        } else if (std::strcmp(argv[i], "--smoke-test") == 0) {
            smokeTest = true;
        } else if (std::strcmp(argv[i], "--component-gallery") == 0) {
            componentGallery = true;
        } else if (std::strcmp(argv[i], "--alignment-debug") == 0) {
            alignmentDebug = true;
        }
    }
    const auto smokeDirectory = qEnvironmentVariable("FANCY_SMOKE_DIRECTORY");
    if (smokeTest && !smokeDirectory.isEmpty()) {
        QSettings::setDefaultFormat(QSettings::IniFormat);
        QSettings::setPath(QSettings::IniFormat, QSettings::UserScope, smokeDirectory);
        QSettings settings;
        settings.setValue("storage/databaseFolder", smokeDirectory + "/database");
        settings.sync();
        if (settings.status() != QSettings::NoError)
            return 1;
    }
    const auto logPath = startDiagnostics();
    qInfo() << "Starting fancy.ai" << QSysInfo::prettyProductName() << QSysInfo::currentCpuArchitecture()
            << "Qt" << qVersion() << "session" << qEnvironmentVariable("XDG_SESSION_TYPE")
            << "AppImage" << qEnvironmentVariableIsSet("APPIMAGE");
    QGuiApplication app(argc, argv);
    qInfo() << "Qt platform" << QGuiApplication::platformName();
    QQuickStyle::setStyle("Basic");
    app.setDesktopFileName("fancy.ai");

    Backend backend;
    ThemeSettings settings;
    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty("showAlignmentDebug", alignmentDebug);
    engine.rootContext()->setContextProperty("aiBackend", &backend);
    engine.rootContext()->setContextProperty("themeSettings", &settings);
    engine.rootContext()->setContextProperty("diagnosticLogPath", logPath);
    engine.rootContext()->setContextProperty("promptForDatabase", chooseDatabase);
    engine.loadFromModule("FancyAi", componentGallery ? "ComponentGallery" : "Main");
    if (engine.rootObjects().isEmpty()) {
        qCritical("Could not load the main QML window.");
        return 1;
    }
    if (auto *window = qobject_cast<QQuickWindow *>(engine.rootObjects().first())) {
        QObject::connect(window, &QQuickWindow::sceneGraphError, &app,
                         [](QQuickWindow::SceneGraphError error, const QString &message) {
            qCritical() << "Qt Quick scene graph error" << error << message;
        });
    }
    qInfo("Main window loaded.");
    if (smokeTest)
        QTimer::singleShot(750, &app, &QCoreApplication::quit);
    const int result = app.exec();
    qInfo() << "Exiting fancy.ai with code" << result;
    return result;
}
