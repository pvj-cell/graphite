import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: root
    visible: false
    property bool active: false
    property var values: []
    property string lastFrame: ""
    readonly property int barCount: 48
    readonly property int maxAmplitude: 1000

    function acceptFrame(line) {
        if (!active) return
        const frame = line.trim()

        if (frame === lastFrame && values.length === barCount) {
            frameTimeout.restart()
            return
        }

        const fields = frame.split(";")
        if (fields[fields.length - 1] === "") fields.pop()
        if (fields.length !== barCount) return
        const next = []
        for (let i = 0; i < barCount; ++i) {
            if (!/^\d+$/.test(fields[i])) return
            const value = Number(fields[i])
            if (!Number.isFinite(value) || value < 0 || value > maxAmplitude) return
            next.push(value / maxAmplitude)
        }
        lastFrame = frame
        values = next
        frameTimeout.restart()
    }

    onActiveChanged: {
        if (!active) {
            frameTimeout.stop()
            values = []
        }
    }

    Timer {
        id: frameTimeout
        interval: 1000
        repeat: false
        onTriggered: root.values = []
    }

    Process {
        id: cavaProcess
        command: ["cava", "-p", Quickshell.shellPath("config/cava.conf")]
        running: root.active
        stdout: SplitParser {
            splitMarker: "\n"
            onRead: line => root.acceptFrame(line)
        }
        stderr: SplitParser {
            onRead: line => {
                if (line.trim().length > 0) console.warn("[AudioSpectrum]", line)
            }
        }
        onExited: (code, status) => {
            frameTimeout.stop()
            root.values = []
            if (root.active && code !== 0)
                console.warn("[AudioSpectrum] CAVA exited:", code, status)
        }
    }
}
