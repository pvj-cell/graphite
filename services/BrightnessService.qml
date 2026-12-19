import QtQuick
import Quickshell.Io

Item {
    id: root
    visible: false
    property int brightness: -1
    property int keyboardLevel: -1
    property bool keyboardNotify: false
    signal levelEvent(string kind, int value)
    signal failed(string message)
    readonly property bool brightnessBusy: writeBrightness.running
    readonly property bool keyboardBusy: writeKeyboard.running || keyboardReader.running
    Process {
        id: brightnessMonitor
        running: true
        command: ["sh", "-c", "read_level() { brightnessctl -d intel_backlight -m; }; read_level; udevadm monitor --kernel --subsystem-match=backlight | while IFS= read -r line; do case \"$line\" in *change*intel_backlight*) read_level;; esac; done"]
        stdout: SplitParser {
            onRead: line => {
                const fields = line.trim().split(",")
                if (fields.length < 5 || fields[0] !== "intel_backlight") return
                const current = Number(fields[2])
                const maximum = Number(fields[4])
                if (!Number.isFinite(current) || !Number.isFinite(maximum) || maximum <= 0) return
                const value = Math.round(current * 100 / maximum)
                const changed = root.brightness >= 0 && root.brightness !== value
                root.brightness = value
                if (changed) root.levelEvent("brightness", value)
            }
        }
        onExited: { root.brightness = -1; brightnessReconnect.restart() }
    }
    Timer { id: brightnessReconnect; interval: 2000; onTriggered: brightnessMonitor.running = true }

    Process {
        id: keyboardHardwareMonitor
        running: true

        command: ["python3", "-u", "-c", "import errno\nimport os\nimport select\n\npath = \"/sys/class/leds/asus::kbd_backlight/brightness_hw_changed\"\n\nfd = os.open(path, os.O_RDONLY)\n\ndef acknowledge():\n    os.lseek(fd, 0, os.SEEK_SET)\n    try:\n        os.read(fd, 64)\n    except OSError as error:\n        if error.errno != errno.ENODATA:\n            raise\n\ntry:\n    poller = select.poll()\n    poller.register(fd, select.POLLPRI | select.POLLERR)\n\n    acknowledge()\n    print(\"ready\", flush=True)\n\n    while True:\n        for _, flags in poller.poll():\n            if flags & (select.POLLHUP | select.POLLNVAL):\n                raise OSError(\"Keyboard backlight device unavailable\")\n\n            if not (flags & select.POLLPRI):\n                raise OSError(\"Keyboard backlight event failure\")\n\n            acknowledge()\n            print(\"changed\", flush=True)\nfinally:\n    os.close(fd)"]

        stdout: SplitParser {
            onRead: line => {
                const event = line.trim()

                if (event === "changed")
                    root.refreshKeyboard(true)
                else if (event === "ready")
                    root.refreshKeyboard(false)
            }
        }

        stderr: StdioCollector {
            id: keyboardHardwareError
        }

        onExited: (code, status) => {
            if (code !== 0)
                console.warn(
                    "Keyboard hardware monitor:",
                    code,
                    keyboardHardwareError.text
                )
        }
    }

    property bool keyboardRefreshPending: false
    function refreshKeyboard(notify) {
        if (notify) keyboardNotify = true
        if (keyboardReader.running) keyboardRefreshPending = true
        else keyboardReader.running = true
    }
    Process {
        id: keyboardReader
        command: ["brightnessctl", "-d", "asus::kbd_backlight", "get"]
        stdout: StdioCollector {
            onStreamFinished: {
                const raw = text.trim()
                if (!/^[0-3]$/.test(raw)) {
                    if (!root.keyboardRefreshPending)
                        root.keyboardNotify = false
                    return
                }
                const value = Number(raw)
                const changed = root.keyboardLevel !== value
                root.keyboardLevel = value
                if (root.keyboardNotify && changed) root.levelEvent("keyboard", value)
                if (!root.keyboardRefreshPending)
                    root.keyboardNotify = false
            }
        }
        onExited: {
            if (root.keyboardRefreshPending) {
                root.keyboardRefreshPending = false
                keyboardRetry.restart()
            }
        }
    }
    Timer { id: keyboardRetry; interval: 25; onTriggered: root.refreshKeyboard(false) }

    Component.onCompleted: refreshKeyboard(false)
    function setBrightness(value) {
        if (brightnessBusy || brightness < 0) return
        writeBrightness.command = ["brightnessctl", "-d", "intel_backlight", "set", Math.round(value) + "%"]
        writeBrightness.running = true
    }
    Process {
        id: writeBrightness
        onExited: (code, status) => { if (code !== 0) root.failed("Brightness change failed") }
    }
    function setKeyboard(value) {
        if (keyboardBusy || keyboardLevel < 0) return
        writeKeyboard.command = ["brightnessctl", "-d", "asus::kbd_backlight", "set", String(value)]
        writeKeyboard.running = true
    }
    Process {
        id: writeKeyboard
        onExited: (code, status) => {
            if (code !== 0) root.failed("Keyboard brightness change failed")
            root.refreshKeyboard(code === 0)
        }
    }
}
