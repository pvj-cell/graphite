import QtQuick
import QtQuick.Layouts
GridLayout {
    id:root
    required property var theme
    required property var monitor
    columns:3; rows:2; columnSpacing:10; rowSpacing:10
    CpuCard { Layout.fillWidth:true; Layout.fillHeight:true; Layout.preferredWidth:1; Layout.preferredHeight:1; theme:root.theme; monitor:root.monitor }
    MemoryCard { Layout.fillWidth:true; Layout.fillHeight:true; Layout.preferredWidth:1; Layout.preferredHeight:1; theme:root.theme; monitor:root.monitor }
    StorageCard { Layout.fillWidth:true; Layout.fillHeight:true; Layout.preferredWidth:1; Layout.preferredHeight:1; theme:root.theme; monitor:root.monitor }
    BatteryCard { Layout.fillWidth:true; Layout.fillHeight:true; Layout.preferredWidth:1; Layout.preferredHeight:1; theme:root.theme; monitor:root.monitor }
    TemperatureCard { Layout.fillWidth:true; Layout.fillHeight:true; Layout.preferredWidth:1; Layout.preferredHeight:1; theme:root.theme; monitor:root.monitor }
    NetworkCard { Layout.fillWidth:true; Layout.fillHeight:true; Layout.preferredWidth:1; Layout.preferredHeight:1; theme:root.theme; monitor:root.monitor }
}
