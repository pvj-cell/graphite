import QtQuick
import Quickshell.Io
import Quickshell.Services.Notifications

NotificationServer {
    id: root
    keepOnReload: true
    bodySupported: true
    bodyMarkupSupported: false
    actionsSupported: true
    imageSupported: true
    extraHints: ["image-path", "image_path"]
    persistenceSupported: false
    inlineReplySupported: false
    property bool dnd: false
    property bool ready: false
    property bool dirty: false
    property string storageError: ""
    property var history: []
    property var live: []
    required property var niri
    property var retained: []
    signal openingApplication()
    function appId(entry) {
        const id = String(entry.desktop || entry.app || "").trim().replace(/\.desktop$/i, "")
        return /^[A-Za-z0-9_][A-Za-z0-9_.-]*$/.test(id) ? id : ""
    }
    function windowFor(entry) {
        const id = appId(entry).toLowerCase()
        return id && niri.windows.find(w => String(w.app_id || "").toLowerCase() === id)
    }
    function defaultAction(n) {
        if (!n) return null
        return Array.from(n.actions || []).find(a => a.identifier === "default") || null
    }
    function canOpen(entry) {
        const record = retained.find(r => r.key === entry.key)
        return !!(record && defaultAction(record.notification)) || !!windowFor(entry) || !!appId(entry)
    }
    function activate(entry, allowLaunch) {
        const w = windowFor(entry)
        if (w) niri.focusWindow(w.id)
        else if (allowLaunch && appId(entry) && !launch.running) {
            launch.command = ["gtk-launch", appId(entry)]
            launch.running = true
        }
    }
    property Process launch: Process {
        onExited: (code, status) => { if (code !== 0) console.warn("Notification application launch failed", code) }
    }
    function invokeAction(n, action) {
        if (!n || !action) return
        const entry = {app: String(n.appName), desktop: String(n.desktopEntry || "")}
        const isDefault = action.identifier === "default"
        action.invoke()
        if (isDefault) activate(entry, false)
    }
    function openEntry(entry) {
        const record = retained.find(r => r.key === entry.key)
        const action = record ? defaultAction(record.notification) : null
        if (!action && !canOpen(entry)) return
        openingApplication()
        if (action) invokeAction(record.notification, action)
        else activate(entry, true)
    }
    function hideToast(n) {
        live = live.filter(x => x !== n)
        if (!retained.some(r => r.notification === n)) n.expire()
    }
    function prune() {
        const dropped = retained.filter(r => !history.some(h => h.key === r.key))
        retained = retained.filter(r => history.some(h => h.key === r.key))
        dropped.forEach(r => { if (r.notification) r.notification.dismiss() })
    }
    readonly property int unread: history.filter(n => n.unread).length
    property bool viewing: false
    function save() {
        dirty = true
        if (ready && !writer.running) flush()
    }
    function flush() {
        if (!dirty || writer.running || !ready) return
        dirty = false
        writer.command = ["sh", "-c", "umask 077; d=\"${XDG_STATE_HOME:-$HOME/.local/state}/quickshell\"; mkdir -p \"$d\" && t=$(mktemp \"$d/.notifications.XXXXXX\") && { printf '%s' \"$1\" > \"$t\" && mv -f \"$t\" \"$d/notifications.json\" || { rm -f \"$t\"; exit 1; }; }", "sh", JSON.stringify({dnd:dnd, history:history})]
        writer.running = true
    }
    property Process writer: Process {
        onExited: (code, status) => {
            root.storageError = code === 0 ? "" : "Could not save notification history"
            if (code === 0 && root.dirty) Qt.callLater(root.flush)
        }
    }
    property Process reader: Process {
        command: ["sh", "-c", "f=\"${XDG_STATE_HOME:-$HOME/.local/state}/quickshell/notifications.json\"; if [ -f \"$f\" ]; then cat \"$f\"; fi"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    if (text.trim()) {
                        const data = JSON.parse(text)
                        root.dnd = data.dnd === true
                        if (Array.isArray(data.history)) root.history = root.history.concat(data.history).slice(0,100)
                    }
                } catch(e) { root.storageError = "Could not read notification history" }
            }
        }
        onExited: (code, status) => { root.ready = true; if (root.dirty) root.flush() }
    }
    Component.onCompleted: reader.running = true
    function markRead() {
        if (!unread) return
        history = history.map(n => Object.assign({}, n, {unread:false}))
        save()
    }
    function remove(key) { history = history.filter(n => n.key !== key); prune(); save() }
    function clear() { history = []; prune(); save() }

    // Only the in-process transport starts and resolves this request.
    property QtObject _criticalState: QtObject {
        id: critical
        property var delivery: null
        readonly property var toasts: new Map()
    }

    function beginCriticalDelivery(icon: string, summary: string, body: string): void {
        critical.delivery = {icon: icon, summary: summary, body: body, candidates: new Map()}
    }

    function finishCriticalDelivery(receiptId: var): void {
        const delivery = critical.delivery
        critical.delivery = null
        if (delivery === null) return

        for (const [id, n] of delivery.candidates) {
            if (id !== receiptId) {
                applyDnd(n)
                continue
            }

            // Display the internally supplied content. Notify replacements can
            // mutate the native object, whose close/expire lifecycle we reuse.
            const toast = Object.freeze({
                appName: "Graphite",
                appIcon: delivery.icon,
                summary: delivery.summary,
                body: delivery.body,
                urgency: NotificationUrgency.Critical,
                expireTimeout: -1,
                hints: Object.freeze({}),
                actions: Object.freeze([]),
                image: "",
                dismiss: () => n.dismiss(),
                expire: () => n.expire()
            })
            critical.toasts.set(n, toast)
            live = live.concat([toast])
        }
    }

    function applyDnd(n): void {
        if (dnd) {
            Qt.callLater(() => { if (n) root.hideToast(n) })
        } else {
            live = live.filter(x => x !== n).concat([n])
        }
    }
    function toggleDnd() {
        if (!ready) return
        dnd = !dnd
        if (dnd) {
            const allowed = new Set(critical.toasts.values())
            const pending = live.filter(n => !allowed.has(n))
            live = live.filter(n => allowed.has(n))
            pending.forEach(n => hideToast(n))
        }
        save()
    }
    onNotification: n => {
        const key = String(Date.now()) + "-" + String(n.id) + "-" + String(Math.random())
        if (!n.transient) {
            history = [{key:key, app:String(n.appName), desktop:String(n.desktopEntry || ""), icon:String(n.appIcon), summary:String(n.summary).slice(0,512), body:String(n.body).slice(0,4096), time:Date.now(), unread:!viewing}].concat(history).slice(0,100)
            save()
        }
        n.tracked = true
        // Keep only actionable, non-transient notifications in memory.
        if (!n.transient && defaultAction(n)) {
            retained = retained.filter(r => r.notification !== n).concat([{key:key, notification:n}])
        }
        n.closed.connect(() => {
            const toast = critical.toasts.get(n)
            critical.toasts.delete(n)
            critical.delivery?.candidates.delete(n.id >>> 0)
            root.live = root.live.filter(x => x !== n && x !== toast)
            root.retained = root.retained.filter(r => r.notification !== n)
        })
        prune()
        const delivery = critical.delivery
        // This filter only limits which notifications wait for a reply. The
        // verified reply's server-assigned ID is the authority to show a toast.
        if (delivery !== null && !n.lastGeneration && !n.transient
            && n.appName === "Graphite" && n.appIcon === delivery.icon
            && n.summary === delivery.summary && n.body === delivery.body) {
            delivery.candidates.set(n.id >>> 0, n)
            return
        }
        applyDnd(n)
    }
}
