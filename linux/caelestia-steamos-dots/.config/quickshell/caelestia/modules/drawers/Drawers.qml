pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import Caelestia.Config
import qs.services

Variants {
    model: Screens.screens

    Scope {
        id: scope

        required property ShellScreen modelData

        ContentWindow {
            id: content

            screen: scope.modelData
        }

        // The bar's own window sets ExclusionMode.Ignore because it spans the whole
        // screen, and layer-shell only honours an exclusive zone on a surface anchored
        // to one edge. Without this strut KWin tiles and maximises windows underneath
        // the bar. One window anchored to the bar's edge only -- the earlier all-edge
        // version was what crashed, so it is deliberately not resurrected here.
        PanelWindow {
            id: barStrut

            readonly property string pos: Config.bar.position
            readonly property int zone: content.barExclusiveZone

            screen: scope.modelData
            WlrLayershell.namespace: "panel"
            WlrLayershell.layer: WlrLayer.Bottom
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            color: "transparent"
            mask: Region {}

            anchors.left: pos !== "right"
            anchors.right: pos !== "left"
            anchors.top: pos !== "bottom"
            anchors.bottom: pos !== "top"

            implicitWidth: 1
            implicitHeight: 1
            exclusiveZone: zone
            visible: zone > 0
        }
    }
}
