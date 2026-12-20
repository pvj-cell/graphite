import QtQml

QtObject {
    id: root

    required property var transport

    property int totalSeconds: 300
    property real remainingMs: 300000
    property double deadlineMs: 0
    property string phase: "idle"

    readonly property int remainingSeconds:
        Math.max(0, Math.ceil(remainingMs / 1000))

    readonly property bool running: phase === "running"
    readonly property bool paused: phase === "paused"
    readonly property bool editable:
        phase === "idle" || phase === "finished"

    readonly property string remainingText:
        formatTime(remainingSeconds)
    readonly property string totalText:
        formatTime(totalSeconds)

    readonly property Timer _ticker: Timer {
        interval: 1000
        repeat: true
        running: root.running
        onTriggered: root.refresh()
    }

    function formatTime(seconds: int): string {
        const minutes = Math.floor(seconds / 60)
        const remainder = seconds % 60

        return String(minutes).padStart(2, "0")
            + ":" + String(remainder).padStart(2, "0")
    }

    function setDuration(text: string): bool {
        if (!editable)
            return false

        const value = text.trim()

        if (!/^\d{1,2}$/.test(value))
            return false

        const minutes = Number(value)

        if (!Number.isInteger(minutes)
            || minutes < 1 || minutes > 60)
            return false

        totalSeconds = minutes * 60
        reset()
        return true
    }

    function toggle(): void {
        if (running) {
            refresh()

            if (running) {
                phase = "paused"
                deadlineMs = 0
            }
            return
        }

        if (!paused)
            remainingMs = totalSeconds * 1000

        deadlineMs = Date.now() + remainingMs
        phase = "running"
    }

    function reset(): void {
        phase = "idle"
        deadlineMs = 0
        remainingMs = totalSeconds * 1000
    }

    function refresh(): void {
        if (!running)
            return

        remainingMs = Math.max(0, deadlineMs - Date.now())

        if (remainingMs === 0) {
            phase = "finished"
            deadlineMs = 0

            transport.send(
                "alarm-symbolic",
                "Timer finished",
                "Your timer (" + totalText + ") has ended.",
                "1"
            )
        }
    }
}
