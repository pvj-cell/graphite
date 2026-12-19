import QtQuick
SystemCard {
    id:root
    required property var monitor
    function pct(v) { return isFinite(v)&&v>=0 ? Math.round(v)+"%" : "—" }
    function gib(v) { return v>=0 ? (v/1073741824).toFixed(1) : "—" }
    function rate(v) { return v<0 ? "—" : v>=1048576 ? (v/1048576).toFixed(1)+" MiB/s" : v>=1024 ? (v/1024).toFixed(1)+" KiB/s" : Math.round(v)+" B/s" }
    function temp(v) { return v>=0 ? Math.round(v)+"°C" : "—" }
    heading:"Network"
    valueText:rate(monitor.downloadRate)
    subtitle:monitor.networkInterface || "No default route"
    details: [ SystemGraph { anchors { left:parent.left; right:parent.right; top:parent.top; bottom:parent.bottom; bottomMargin:16 }
        theme:root.theme; samples:root.monitor.history; metric:"net"; dynamicScale:true }, SystemDetail { anchors.bottom:parent.bottom; width:parent.width; theme:root.theme; text:"↑ "+root.rate(root.monitor.uploadRate)+"  ·  ↓ graph" } ]
}
