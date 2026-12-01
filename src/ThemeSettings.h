#pragma once

#include <QObject>
#include <QVariantMap>
#include <QUrl>

class ThemeSettings : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QVariantMap values READ values NOTIFY changed)
    Q_PROPERTY(QUrl image READ image NOTIFY wallpaperChanged)
    Q_PROPERTY(double imageLuminance READ imageLuminance NOTIFY changed)
public:
    explicit ThemeSettings(QObject *parent = nullptr);
    QVariantMap values() const { return m_values; }
    QUrl image() const;
    double imageLuminance() const { return m_luminance; }
    Q_INVOKABLE void setValue(const QString &key, const QVariant &value);
    Q_INVOKABLE QString chooseImage(const QUrl &url);
    Q_INVOKABLE void removeImage();
    Q_INVOKABLE void reset();

signals:
    void changed();
    void wallpaperChanged();

private:
    QVariantMap m_values;
    double m_luminance = 0;
};
