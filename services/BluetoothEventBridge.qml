pragma ComponentBehavior: Bound
import QtQml
import QtQml.Models
import Quickshell
import Quickshell.Bluetooth

Scope {
    id: root

    required property SystemEventService detector
    required property SystemNotificationTransport transport
    property var deviceModel: Bluetooth.devices

    // Bound the retention of devices temporarily absent from the BlueZ model.
    // Connected or disconnected devices still in the model keep their latch.
    readonly property int removedDeviceLimit: 32
    readonly property var removedDevices: new Set()

    Instantiator {
        id: devices
        model: root.deviceModel

        onObjectRemoved: (index, item) => {
            const object = item as DeviceWatch
            const key = object.deviceId
            object.deviceId = ""
            if (!key || !object.hadValidTelemetry)
                return

            root.removedDevices.add(key)
            if (root.removedDevices.size > root.removedDeviceLimit) {
                const oldest = root.removedDevices.values().next().value
                root.removedDevices.delete(oldest)
                root.detector.forgetBluetoothDevice(oldest)
            }
        }

        delegate: DeviceWatch { bridge: root }
    }

    component DeviceWatch: QtObject {
        required property BluetoothEventBridge bridge
        required property var modelData
        property string deviceId: ""
        property bool hadValidTelemetry: false
        property var previousConnection: null
        readonly property var connectionState: modelData?.state
        readonly property var sample: [
            modelData?.connected === true,
            modelData?.batteryAvailable === true,
            modelData?.battery
        ]

        Component.onCompleted: {
            deviceId = modelData?.dbusPath || ""
            bridge.removedDevices.delete(deviceId)
            readConnection()
            Qt.callLater(readDevice)
        }
        onSampleChanged: Qt.callLater(readDevice)
        onConnectionStateChanged: readConnection()

        function readConnection(): void {
            if (!deviceId || modelData?.dbusPath !== deviceId)
                return

            let connected

            if (connectionState === BluetoothDeviceState.Connected)
                connected = true
            else if (connectionState === BluetoothDeviceState.Disconnected)
                connected = false
            else
                return

            const previous = previousConnection
            previousConnection = connected

            bridge.detector.updateBluetoothConnection(
                deviceId, previous, connected
            )
        }

        function readDevice(): void {
            if (!deviceId || modelData?.dbusPath !== deviceId)
                return
            const [connected, available, fraction] = sample
            if (!connected || !available || typeof fraction !== "number"
                || !Number.isFinite(fraction) || fraction < 0 || fraction > 1)
                return
            hadValidTelemetry = true
            bridge.detector.updateBluetooth(deviceId, true, true,
                Number((fraction * 100).toPrecision(15)))
        }
    }

    Connections {
        target: root.detector
        function onEventDetected(kind: string, deviceId: string, percentage: var, bypassDnd: bool): void {
            if (kind !== "bluetooth-battery-low"
                && kind !== "bluetooth-connected"
                && kind !== "bluetooth-disconnected")
                return

            for (let i = 0; i < devices.count; ++i) {
                const object = devices.objectAt(i) as DeviceWatch
                if (!object || object.deviceId !== deviceId)
                    continue

                const device = object.modelData
                const alias = String(device?.name || "").replace(/[\u0000-\u001f\u007f]/g, " ").trim()
                const hardwareName = String(device?.deviceName || "").replace(/[\u0000-\u001f\u007f]/g, " ").trim()
                const name = alias || hardwareName || "Bluetooth device"
                const icon = device?.icon
                const notificationIcon = icon && Quickshell.hasThemeIcon(icon)
                    ? icon : "bluetooth-symbolic"

                if (kind === "bluetooth-battery-low") {
                    root.transport.send(notificationIcon,
                        "Low Bluetooth battery",
                        name + " battery level is at " + percentage + "%.", "1")
                } else {
                    root.transport.send(notificationIcon,
                        kind === "bluetooth-connected"
                            ? "Bluetooth connected"
                            : "Bluetooth disconnected",
                        name, "1")
                }
                return
            }
        }
    }
}
