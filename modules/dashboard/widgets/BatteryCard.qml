import QtQuick
SystemCard {
    id:root
    required property var monitor
    function pct(v) { return isFinite(v)&&v>=0 ? Math.round(v)+"%" : "—" }
    function gib(v) { return v>=0 ? (v/1073741824).toFixed(1) : "—" }
    function rate(v) { return v<0 ? "—" : v>=1048576 ? (v/1048576).toFixed(1)+" MiB/s" : v>=1024 ? (v/1024).toFixed(1)+" KiB/s" : Math.round(v)+" B/s" }
    function temp(v) { return v>=0 ? Math.round(v)+"°C" : "—" }
    function remaining(){let m=monitor; if(m.batteryState!=="Discharging"||m.batteryPower<=0||m.batteryEnergy<0)return "—"; let n=Math.round(60*m.batteryEnergy/m.batteryPower);return Math.floor(n/60)+"h "+n%60+"m"}
    heading:"Battery"
    valueText:pct(monitor.batteryPercent)
    subtitle:(monitor.batteryState||"—")+(monitor.batteryPower>=0 ? " · "+monitor.batteryPower.toFixed(1)+" W" : "")
    details: [ SystemMeter { width:parent.width; theme:root.theme; value:root.monitor.batteryPercent }, SystemDetail { y:16; width:parent.width; theme:root.theme; text:"Remaining: "+root.remaining() }, SystemDetail { anchors.bottom:parent.bottom; width:parent.width; theme:root.theme; text:"Capacity: "+(root.monitor.batteryFull>=0?root.monitor.batteryFull.toFixed(1)+" Wh":"—") } ]
}
