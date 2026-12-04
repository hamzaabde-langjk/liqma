import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

import qs
import "components" as Components
import "windows" as Windows

Rectangle {
    id: root
    anchors.fill: parent
    Windows.Background {}
    Components.ZBar {}
    Components.WaterSidebar {}

    SocketServer {
        id: socket
        property variant geom: null

        Component.onDestruction: {
            if (socket.geom != null) socket.geom.destroy()
        }

        active: true
        path: "/tmp/quickshell_zephyr.sock"
        handler: Socket {
            id: handler
            onConnectedChanged: console.log(connected ? "new connection!" : "connection dropped!")
            parser: SplitParser {
                onRead: msg => {
                    if (msg == "geom") {
                        if (socket.geom != null) socket.geom.destroy()
                        var c = Qt.createComponent(Qt.resolvedUrl("windows/Geom.qml"))
                        if (c.status === Component.Ready) {
                            socket.geom = c.createObject(root)
                            socket.geom.socket = handler
                        }
                    }
                    if (msg == "exitgeom") {
                        if (socket.geom != null) socket.geom.destroy()
                    }
                }
            }
        }
    }
}
