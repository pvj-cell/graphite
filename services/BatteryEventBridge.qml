import QtQml
import Quickshell
import Quickshell.Services.UPower

Scope {
    id: root

    required property SystemEventService detector
    required property SystemNotificationTransport transport
    property var powerSource: UPower

    readonly property var battery: powerSource.displayDevice
    readonly property var snapshot: [
        powerSource.onBattery,
        battery && battery.ready && battery.isPresent && battery.powerSupply
            && battery.type === UPowerDeviceType.Battery,
        battery ? battery.state : UPowerDeviceState.Unknown,
        battery ? battery.percentage : NaN
    ]

    onSnapshotChanged: Qt.callLater(readPower)
    Component.onCompleted: Qt.callLater(readPower)

    function readPower(): void {
        const [onBattery, available, state, fraction] = snapshot
        if (!available || state === UPowerDeviceState.Unknown
            || typeof fraction !== "number" || !Number.isFinite(fraction)
            || fraction < 0 || fraction > 1) {
            detector.updatePower(null, null)
            return
        }

        const discharging = state === UPowerDeviceState.Discharging
            || state === UPowerDeviceState.PendingDischarge || state === UPowerDeviceState.Empty
        const externalPower = state === UPowerDeviceState.Charging
            || state === UPowerDeviceState.PendingCharge || state === UPowerDeviceState.FullyCharged
        // The root bool and device state arrive independently. Preserve the
        // last valid snapshot while they disagree, including at startup.
        if ((onBattery === true && discharging) || (onBattery === false && externalPower))
            detector.updatePower(onBattery, Number((fraction * 100).toPrecision(15)))
    }

    Connections {
        target: root.detector
        function onEventDetected(kind: string, deviceId: string, percentage: var, bypassDnd: bool): void {
            let notice
            switch (kind) {
            case "laptop-battery-low":
                notice = ["battery-caution-symbolic", "Low battery",
                    "Battery level is at " + percentage + "%.", "1"]
                break
            case "laptop-battery-critical":
                const body = "Battery level is at " + percentage + "%. Connect your charger."
                if (deviceId === "" && bypassDnd) {
                    root.transport.sendCriticalBattery(body)
                    return
                }
                notice = ["battery-empty-symbolic", "Critical battery", body, "2"]
                break
            case "charger-connected":
                notice = ["battery-full-charging-symbolic", "Charger connected",
                    "Connected to external power.", "1"]
                break
            case "charger-disconnected":
                notice = ["battery-symbolic", "Charger disconnected",
                    "Running on battery power.", "1"]
                break
            default:
                return
            }

            root.transport.send(...notice)
        }
    }
}
