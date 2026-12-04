// shell.qml - يجب أن يكون هكذا
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import "components" as Components

import qs

ShellRoot {
    id: root
    
    Main { }
   // Components.WaterSidebar {}
    Component.onCompleted: {
        print(Colors.cPrimary)  // ✅ استخدم cPrimary
        print(Hyprland.activeWorkspace)
        
        if (Config.autoWorkspaceFontSize) {
            Config.workspaceFontSize = Config.barHeight
        }
    }
}
