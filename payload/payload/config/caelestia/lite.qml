pragma ComponentBehavior: Bound
import QtQml
import Quickshell
import Caelestia.Config
import "modules/background"
import "modules/drawers"
import "modules/termkeys"
import "services" as Services
import qs.services

ShellRoot {
    readonly property bool _appIdentifiersSet: (function() {
        Qt.application.organization = "Caelestia";
        Qt.application.domain = "caelestia.dots";
        Qt.application.name = "caelestia-shell";
        return true;
    })()

    Component.onCompleted: {
        GlobalConfig.appearance.font.icon.family = "Material Icons Round";
        GlobalConfig.appearance.font.body.family = "Inter";
        GlobalConfig.appearance.font.clock = "Inter";
    }
    Background {}
    Drawers {}
    TerminalKeys {}
}
