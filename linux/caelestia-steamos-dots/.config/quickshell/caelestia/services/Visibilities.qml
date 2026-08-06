pragma Singleton

import Quickshell
import qs.components
import qs.services

Singleton {
    property var screens: new Map()
    property var bars: new Map()
    property string launcherInitialSearch: ""
    property string initialSidebarTab: "notifications"
    property bool isCaelestiaMode: false

    // visibilities/return are deliberately untyped. Annotating the composite type
    // DrawerVisibilities (components/DrawerVisibilities.qml) puts a compilation-unit-owned
    // QMetaType into this singleton's property cache; when the metaobject is first built
    // -- which happens lazily, mid-binding, during another object's finalize -- Qt 6.9.1
    // serializes that metatype's name and can strlen a dangling pointer, segfaulting at
    // startup. ShellScreen is fine, it is C++-registered. Annotations here only add
    // coercion; every call site already passes a DrawerVisibilities.
    function load(screen: ShellScreen, visibilities: var): void {
        screens.set(Hypr.monitorFor(screen), visibilities);
    }

    function registerBar(screen: ShellScreen, barWrapper: var): void {
        bars.set(screen.name, barWrapper);
        bars = new Map(bars); // Force QML property change notification by changing the Map reference
    }

    function getForActive(): var {
        return screens.get(Hypr.focusedMonitor) || screens.values().next().value;
    }
}
