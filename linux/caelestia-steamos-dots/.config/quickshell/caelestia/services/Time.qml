pragma Singleton

import QtQuick
import Quickshell
import Caelestia.Config

Singleton {
    property alias enabled: clock.enabled
    readonly property date date: clock.date
    readonly property int hours: clock.hours
    readonly property int minutes: clock.minutes
    readonly property int seconds: clock.seconds

    readonly property string timeStr: format(GlobalConfig.services.useTwelveHourClock ? "hh:mm:A" : "hh:mm")
    readonly property list<string> timeComponents: timeStr.split(":")
    readonly property string hourStr: timeComponents[0] ?? ""
    readonly property string minuteStr: timeComponents[1] ?? ""
    readonly property string amPmStr: timeComponents[2] ?? ""

    function format(fmt: string): string {
        return Qt.formatDateTime(clock.date, fmt);
    }

    SystemClock {
        id: clock

        // Minutes, not Seconds: nothing reads `seconds` and no format string uses "ss",
        // so second precision was waking the process 86400x/day instead of 1440x and
        // re-evaluating every timeStr/hourStr/minuteStr binding each tick. On a
        // battery handheld that is pure drain. Restore Seconds only if a consumer
        // starts needing them.
        precision: SystemClock.Minutes
    }
}
