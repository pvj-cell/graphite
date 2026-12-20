import QtQml

QtObject {
    id: root

    property bool active: false
    readonly property bool powerInitialized: state.onBattery !== null
    readonly property bool laptopBatteryAvailable: state.percentage !== null

    // Classification only. This component has no notification transport.
    signal eventDetected(string kind, string deviceId, var percentage, bool bypassDnd)

    readonly property QtObject _storage: QtObject {
        id: state
        property var onBattery: null
        property var percentage: null
        property bool lowLatched: false
        property bool criticalLatched: false
        property var bluetooth: new Map()
    }

    onActiveChanged: if (!active) reset()

    function reset(): void {
        state.onBattery = null
        state.percentage = null
        state.lowLatched = false
        state.criticalLatched = false
        state.bluetooth.clear()
    }

    function _validPercentage(percentage: var): bool {
        return typeof percentage === "number" && Number.isFinite(percentage)
            && percentage >= 0 && percentage <= 100
    }

    // Pass a coherent snapshot. null means unknown, independently for each field.
    function updatePower(onBattery: var, percentage: var): void {
        if (!active)
            return

        const previousPower = state.onBattery
        const currentPower = typeof onBattery === "boolean" ? onBattery : null
        const charge = _validPercentage(percentage) ? percentage : null
        state.onBattery = currentPower
        state.percentage = charge

        let warning = ""
        if (charge !== null) {
            if (charge >= 22)
                state.lowLatched = false
            if (charge >= 12)
                state.criticalLatched = false

            if (currentPower === true) {
                if (charge <= 10 && !state.criticalLatched) {
                    state.criticalLatched = true
                    state.lowLatched = true
                    warning = "laptop-battery-critical"
                } else if (charge <= 20 && !state.lowLatched) {
                    state.lowLatched = true
                    warning = "laptop-battery-low"
                }
            }
        }

        if (warning !== "")
            eventDetected(warning, "", charge, warning === "laptop-battery-critical")

        if (previousPower !== null && currentPower !== null && currentPower !== previousPower)
            eventDetected(currentPower ? "charger-disconnected" : "charger-connected", "", null, false)
    }

    function updateBluetoothConnection(deviceId: string, previous: var, connected: var): void {
        if (!active || deviceId === ""
            || typeof previous !== "boolean"
            || typeof connected !== "boolean"
            || previous === connected)
            return

        eventDetected(
            connected ? "bluetooth-connected" : "bluetooth-disconnected",
            deviceId, null, false
        )
    }

    // Keep a latch across temporary disconnects or missing telemetry.
    function updateBluetooth(deviceId: string, connected: var, batteryAvailable: var, percentage: var): void {
        if (!active || deviceId === "" || connected !== true || batteryAvailable !== true
            || !_validPercentage(percentage))
            return

        const lowLatched = state.bluetooth.get(deviceId) === true
        if (percentage >= 22) {
            state.bluetooth.delete(deviceId)
        } else if (percentage <= 20 && !lowLatched) {
            state.bluetooth.set(deviceId, true)
            eventDetected("bluetooth-battery-low", deviceId, percentage, false)
        }
    }

    // Use only for a deliberately forgotten device, not a transient model removal.
    function forgetBluetoothDevice(deviceId: string): void {
        if (active)
            state.bluetooth.delete(deviceId)
    }
}
