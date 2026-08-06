import QtQuick
import Caelestia.Config
import qs.services

StyledText {
    property real fill
    property int grade: Colours.light ? 0 : -25
    property font fontStyle: Tokens.font.icon.small
    // Always resolve icons against the static ligature font. Some controls
    // pass their body font through fontStyle, which renders the key literally.
    font: ({
        family: "Material Icons Round",
        pixelSize: fontStyle.pixelSize,
        pointSize: fontStyle.pointSize,
        weight: fontStyle.weight,
        bold: fontStyle.bold,
        italic: fontStyle.italic
    })
}
