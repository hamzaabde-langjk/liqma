pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// One shared cava reader for the sidebars. values = 64 numbers in 0..1
Singleton {
    id: root

    readonly property int bars: 64
    property var values: []

    Process {
        running: true
        command: ["cava", "-p", Quickshell.shellPath("cava.conf")]
        stdout: SplitParser {
            onRead: data => {
                var parts = data.split(";")
                var out = []
                for (var i = 0; i < root.bars; i++) {
                    var v = parseFloat(parts[i])
                    out.push(isNaN(v) ? 0 : Math.min(1, v / 100))
                }
                root.values = out
            }
        }
    }
}
