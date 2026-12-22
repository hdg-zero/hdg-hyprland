pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.UPower

// Batterie principale vue par UPower.
Singleton {
    id: root

    readonly property var device: UPower.displayDevice
    readonly property bool present: device?.isPresent ?? false
    // UPower donne un pourcentage, Quickshell le ramène entre 0 et 1.
    readonly property int percentage: present ? Math.round(device.percentage * 100) : 100

    readonly property int state: device?.state ?? UPowerDeviceState.Unknown
    readonly property bool charging: state === UPowerDeviceState.Charging || state === UPowerDeviceState.PendingCharge
    readonly property bool discharging: present && state === UPowerDeviceState.Discharging
    readonly property bool full: state === UPowerDeviceState.FullyCharged

    readonly property bool critical: percentage <= 15
    readonly property bool warning: percentage <= 30
}
