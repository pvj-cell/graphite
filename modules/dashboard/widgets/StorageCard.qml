import QtQuick
SystemCard {
    id:root
    required property var monitor
    function pct(v) { return isFinite(v)&&v>=0 ? Math.round(v)+"%" : "—" }
    function gib(v) { return v>=0 ? (v/1073741824).toFixed(1) : "—" }
    function rate(v) { return v<0 ? "—" : v>=1048576 ? (v/1048576).toFixed(1)+" MiB/s" : v>=1024 ? (v/1024).toFixed(1)+" KiB/s" : Math.round(v)+" B/s" }
    function temp(v) { return v>=0 ? Math.round(v)+"°C" : "—" }
    heading:"Storage"
    valueText:pct(monitor.diskPercent)
    subtitle:gib(monitor.diskUsed)+" / "+gib(monitor.diskTotal)+" GiB"
    details: [ SystemMeter { width:parent.width; theme:root.theme; value:root.monitor.diskPercent }, SystemDetail { y:16; width:parent.width; theme:root.theme; text:"Filesystem: "+(root.monitor.filesystem||"—") }, SystemDetail { anchors.bottom:parent.bottom; width:parent.width; theme:root.theme; text:"Mount point: /" } ]
}
