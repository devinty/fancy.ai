#include "ThemeSettings.h"

#include <QColor>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QImageReader>
#include <QSaveFile>
#include <QSettings>
#include <QStandardPaths>
#include <cmath>

namespace {
const QVariantMap defaults{
    {"cards", 0.8}, {"nav", 0.8}, {"buttons", 0.8}, {"popups", 0.8},
    {"dialogs", 0.8}, {"borders", 1.0}, {"blur", 0.0}, {"dim", 0.22},
    {"fit", "cover"}, {"foliage", false}, {"accent", "#a78bfa"}
};
constexpr qint64 imageLimit = 15 * 1024 * 1024;

QString imagePath()
{
    return QStandardPaths::writableLocation(QStandardPaths::AppDataLocation) + "/wallpaper";
}
}

ThemeSettings::ThemeSettings(QObject *parent) : QObject(parent), m_values(defaults)
{
    QSettings settings;
    settings.beginGroup("surfaceTheme");
    for (auto i = defaults.cbegin(); i != defaults.cend(); ++i) {
        auto saved = settings.value(i.key(), i.value());
        saved.convert(i.value().metaType());
        m_values[i.key()] = saved.isValid() ? saved : i.value();
    }
    m_luminance = settings.value("luminance", 0.0).toDouble();
}

QUrl ThemeSettings::image() const
{
    const auto path = imagePath();
    return QFile::exists(path) ? QUrl::fromLocalFile(path) : QUrl{};
}

void ThemeSettings::setValue(const QString &key, const QVariant &value)
{
    if (!defaults.contains(key))
        return;
    QVariant result = value;
    if (key == "fit") {
        if (!QStringList{"cover", "contain", "tile", "center"}.contains(value.toString()))
            return;
    } else if (key == "accent") {
        const QColor color(value.toString());
        if (!color.isValid())
            return;
        result = color.name();
    } else if (key == "foliage") {
        result = value.toBool();
    } else {
        const auto number = value.toDouble();
        if (!std::isfinite(number))
            return;
        result = qBound(key == "cards" || key == "popups" ? 0.4 : 0.0,
                        number, key == "blur" ? 40.0 : key == "dim" ? 0.8 : 1.0);
    }
    if (m_values.value(key) == result)
        return;
    m_values[key] = result;
    QSettings().setValue("surfaceTheme/" + key, result);
    emit changed();
}

QString ThemeSettings::chooseImage(const QUrl &url)
{
    QFile file(url.toLocalFile());
    if (!url.isLocalFile() || !file.open(QIODevice::ReadOnly) || file.size() <= 0 || file.size() > imageLimit)
        return "Choose a local image no larger than 15 MB.";
    QImageReader reader(&file);
    reader.setDecideFormatFromContent(true);
    if (!QList<QByteArray>{"png", "jpeg", "webp"}.contains(reader.format()))
        return "Choose a PNG, JPG, or WebP image.";
    const auto size = reader.size();
    if (!size.isValid() || qint64(size.width()) * size.height() > 50000000)
        return "The image dimensions are unsupported.";
    reader.setScaledSize(size.scaled(96, 96, Qt::KeepAspectRatio));
    const auto sample = reader.read();
    if (sample.isNull() || !file.seek(0))
        return "The image could not be decoded.";
    const auto path = imagePath();
    QDir().mkpath(QFileInfo(path).absolutePath());
    QSaveFile output(path);
    const auto bytes = file.read(imageLimit + 1);
    if (bytes.size() > imageLimit || file.error() != QFile::NoError
        || !output.open(QIODevice::WriteOnly) || output.write(bytes) != bytes.size() || !output.commit())
        return "The image could not be saved.";
    auto linear = [](double value) { return value <= 0.04045 ? value / 12.92 : std::pow((value + 0.055) / 1.055, 2.4); };
    m_luminance = 0;
    for (int y = 0; y < sample.height(); ++y) {
        for (int x = 0; x < sample.width(); ++x) {
            const auto color = sample.pixelColor(x, y);
            const auto luminance = (0.2126 * linear(color.redF()) + 0.7152 * linear(color.greenF())
                                 + 0.0722 * linear(color.blueF())) * color.alphaF();
            m_luminance = qMax(m_luminance, luminance);
        }
    }
    QSettings().setValue("surfaceTheme/luminance", m_luminance);
    emit wallpaperChanged();
    emit changed();
    return {};
}

void ThemeSettings::removeImage()
{
    QFile::remove(imagePath());
    m_luminance = 0;
    QSettings().remove("surfaceTheme/luminance");
    emit wallpaperChanged();
    emit changed();
}

void ThemeSettings::reset()
{
    m_values = defaults;
    QSettings().remove("surfaceTheme");
    removeImage();
}
