import QtQml
import Quickshell
import Quickshell.Io

Scope {
    id: root
    required property var notifications

    function send(icon: string, title: string, body: string, urgency: string): void {
        delivery.queue.push([icon, title, body, urgency, false])
        delivery.sendNext()
    }

    function sendCriticalBattery(body: string): void {
        delivery.queue.push(["battery-empty-symbolic", "Critical battery", body, "2", true])
        delivery.sendNext()
    }

    Connections {
        target: root.notifications
        function onReadyChanged(): void { delivery.sendNext() }
    }

    Process {
        id: delivery

        property var queue: []
        property bool awaitingCritical: false
        readonly property string notifyScript: [
            'call_bus() { /usr/bin/busctl --user --auto-start=no --timeout=2 -- call "$@"; }',
            'get_owner() { call_bus org.freedesktop.DBus /org/freedesktop/DBus org.freedesktop.DBus GetNameOwner s org.freedesktop.Notifications; }',
            'owner=$(get_owner 2>/dev/null) || exit 10',
            'case "$owner" in \'s ":\'*\'"\') ;; *) exit 10 ;; esac',
            'destination=${owner#s \\"}',
            'destination=${destination%\\"}',
            'pid=$(call_bus org.freedesktop.DBus /org/freedesktop/DBus org.freedesktop.DBus GetConnectionUnixProcessID s "$destination" 2>/dev/null) || exit 10',
            '[ "$pid" = "u $1" ] || exit 11',
            '[ "$(get_owner 2>/dev/null)" = "$owner" ] || exit 10',
            'call_bus "$destination" /org/freedesktop/Notifications org.freedesktop.Notifications Notify susssasa{sv}i Graphite 0 "$2" "$3" "$4" 0 1 urgency y "$5" -1'
        ].join("\n")

        function sendNext(): void {
            if (running || !root.notifications.ready || !queue.length)
                return
            const [icon, title, body, urgency, isCritical] = queue.shift()
            awaitingCritical = isCritical
            if (isCritical)
                root.notifications.beginCriticalDelivery(icon, title, body)
            command = ["/bin/sh", "-c", notifyScript, "graphite-notify",
                String(Quickshell.processId), icon, title, body, urgency]
            running = true
        }

        stdout: StdioCollector { id: receipt }
        stderr: StdioCollector { id: deliveryError }
        onExited: (exitCode, exitStatus) => {
            if (awaitingCritical) {
                const match = exitCode === 0 ? /^u ([0-9]+)$/.exec(receipt.text.trim()) : null
                const id = match ? Number(match[1]) : 0
                root.notifications.finishCriticalDelivery(id > 0 && id <= 0xffffffff ? id : null)
                awaitingCritical = false
            }
            if (exitCode !== 0)
                console.warn("Graphite system notification delivery failed:", exitCode, deliveryError.text.trim())
            Qt.callLater(delivery.sendNext)
        }
    }
}
