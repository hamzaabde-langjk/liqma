import QtQuick
import Quickshell
import Quickshell.Io

// Native liquid Wi-Fi page: live stats, DNS provider, known and other networks (nmcli).
Item {
    id: root
    property var plugin
    property var store
    property var panel

    width: parent ? parent.width : 360
    implicitHeight: col.implicitHeight

    // ---------- state ----------
    property var info: ({ radio: false, connected: false, conn: "", iface: "", ip: "", gateway: "",
                          rx: 0, tx: 0, dnsMode: "dhcp", known: [], others: [] })
    property real rxRate: 0
    property real txRate: 0
    property real lastRx: 0
    property real lastTx: 0
    property double lastT: 0
    property real ping: -1
    property real loss: -1
    property string pwTarget: ""
    property bool customOpen: false

    readonly property string headerTitle: info.connected ? info.conn : "Wi-Fi"
    readonly property string headerSub: !info.radio ? "RADIO OFF" : (info.connected ? "CONNECTED" : "NOT CONNECTED")

    function fmtBytes(n) {
        if (n < 1024) return n + " B"
        if (n < 1048576) return (n / 1024).toFixed(1) + " KB"
        if (n < 1073741824) return (n / 1048576).toFixed(1) + " MB"
        return (n / 1073741824).toFixed(2) + " GB"
    }

    function applyInfo(text) {
        try {
            var o = JSON.parse(text)
            var now = Date.now()
            if (lastT > 0 && o.rx >= lastRx && o.tx >= lastTx) {
                var dt = (now - lastT) / 1000
                if (dt > 0.2) {
                    rxRate = (o.rx - lastRx) / dt
                    txRate = (o.tx - lastTx) / dt
                }
            }
            lastRx = o.rx
            lastTx = o.tx
            lastT = now
            info = o
        } catch (e) {
        }
    }

    function act(args) {
        if (actProc.running) return
        actProc.command = ["bash", Quickshell.shellPath("scripts/wifi-act.sh")].concat(args.map(function (a) { return String(a) }))
        actProc.running = true
    }

    // ---------- processes ----------
    Process {
        id: infoProc
        command: ["python3", Quickshell.shellPath("scripts/wifi-info.py")]
        stdout: StdioCollector {
            onStreamFinished: root.applyInfo(text)
        }
    }

    Process {
        id: pingProc
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var o = JSON.parse(text)
                    root.ping = o.ping === null ? -1 : o.ping
                    root.loss = o.loss === null ? -1 : o.loss
                } catch (e) {
                }
            }
        }
    }

    Process {
        id: actProc
        onExited: (exitCode, exitStatus) => afterAct.restart()
    }

    Timer {
        id: afterAct
        interval: 1200
        onTriggered: if (!infoProc.running) infoProc.running = true
    }

    Timer {
        interval: 1500
        running: root.panel && root.panel.opened
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!infoProc.running) infoProc.running = true
    }

    Timer {
        interval: 5000
        running: root.panel && root.panel.opened && root.info.gateway !== ""
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (pingProc.running) return
            pingProc.command = ["python3", Quickshell.shellPath("scripts/wifi-ping.py"), root.info.gateway]
            pingProc.running = true
        }
    }

    // ---------- layout ----------
    Column {
        id: col
        width: root.width
        spacing: 14

        // radio + rescan
        Row {
            spacing: 8
            WaterToggle {
                width: (col.width - 8) * 0.6
                height: 40
                label: "WI-FI"
                sub: root.info.radio ? "On" : "Off"
                level: root.info.radio ? 1.0 : 0.0
                onClicked: root.act(["radio", root.info.radio ? "off" : "on"])
            }
            WaterToggle {
                width: (col.width - 8) * 0.4
                height: 40
                compact: true
                glyph: "RESCAN"
                onClicked: root.act(["rescan"])
            }
        }

        // stats
        Grid {
            columns: 2
            columnSpacing: 22
            rowSpacing: 7
            width: col.width
            Repeater {
                model: [
                    { k: "Ping", v: root.ping >= 0 ? Math.round(root.ping) + " ms" : "-" },
                    { k: "Packet Loss", v: root.loss >= 0 ? Math.round(root.loss) + "%" : "-" },
                    { k: "Receiving", v: root.fmtBytes(Math.round(root.rxRate)) + "/s" },
                    { k: "Sending", v: root.fmtBytes(Math.round(root.txRate)) + "/s" },
                    { k: "Downloaded", v: root.fmtBytes(root.info.rx) },
                    { k: "Uploaded", v: root.fmtBytes(root.info.tx) },
                    { k: "IP Address", v: root.info.ip || "-" },
                    { k: "Gateway", v: root.info.gateway || "-" }
                ]
                Item {
                    required property var modelData
                    width: (col.width - 22) / 2
                    height: 18
                    Text {
                        text: modelData.k
                        color: "#bfe6fa"
                        font.pixelSize: 11
                        font.family: "monospace"
                    }
                    Text {
                        anchors.right: parent.right
                        text: modelData.v
                        color: "#f2fbff"
                        font.pixelSize: 11
                        font.family: "monospace"
                    }
                }
            }
        }

        // DNS provider
        Text {
            text: "DNS PROVIDER"
            color: "#bfe6fa"
            font.pixelSize: 10
            font.letterSpacing: 2
            font.family: "monospace"
        }
        Row {
            spacing: 8
            Repeater {
                model: [
                    { id: "dhcp", t: "DHCP" },
                    { id: "cloudflare", t: "Cloudflare" },
                    { id: "google", t: "Google" },
                    { id: "custom", t: "Custom" }
                ]
                WaterToggle {
                    required property var modelData
                    width: (col.width - 24) / 4
                    height: 34
                    compact: true
                    glyph: modelData.t
                    unavailable: !root.info.connected
                    level: root.info.dnsMode === modelData.id ? 1.0 : 0.0
                    onClicked: {
                        if (modelData.id === "custom") root.customOpen = !root.customOpen
                        else root.act(["dns", modelData.id, root.info.conn])
                    }
                }
            }
        }
        Rectangle {
            visible: root.customOpen
            width: col.width
            height: 36
            radius: 10
            color: "#33081c3a"
            border.width: 1
            border.color: "#66d8f2ff"
            TextInput {
                id: dnsInput
                anchors.fill: parent
                anchors.margins: 10
                color: "#f2fbff"
                font.pixelSize: 12
                font.family: "monospace"
                verticalAlignment: TextInput.AlignVCenter
                clip: true
                onActiveFocusChanged: if (root.panel) root.panel.editing = activeFocus
                onAccepted: {
                    root.act(["dns", "custom", root.info.conn, text])
                    root.customOpen = false
                }
                Text {
                    visible: dnsInput.text.length === 0
                    anchors.verticalCenter: parent.verticalCenter
                    text: "DNS servers, e.g. 9.9.9.9 149.112.112.112  (Enter)"
                    color: "#7fb8d8"
                    font.pixelSize: 11
                    font.family: "monospace"
                }
            }
        }

        // known networks
        Text {
            text: "KNOWN NETWORKS"
            color: "#bfe6fa"
            font.pixelSize: 10
            font.letterSpacing: 2
            font.family: "monospace"
        }
        Repeater {
            model: root.info.known
            WaterToggle {
                required property var modelData
                width: col.width
                height: 46
                label: modelData.ssid
                sub: modelData.connected ? "Connected" : (modelData.inRange ? modelData.signal + "%  " + modelData.security : "Out of range")
                level: modelData.connected ? 1.0 : 0.0
                onClicked: root.act(modelData.connected ? ["down", modelData.name] : ["up", modelData.name])
            }
        }

        // other networks
        Text {
            text: "OTHER NETWORKS"
            color: "#bfe6fa"
            font.pixelSize: 10
            font.letterSpacing: 2
            font.family: "monospace"
        }
        Repeater {
            model: root.info.others.slice(0, 6)
            WaterToggle {
                required property var modelData
                width: col.width
                height: 46
                label: modelData.ssid
                sub: modelData.signal + "%  " + (modelData.security === "" ? "open" : modelData.security)
                onClicked: {
                    if (modelData.security === "") root.act(["connect", modelData.ssid, ""])
                    else root.pwTarget = root.pwTarget === modelData.ssid ? "" : modelData.ssid
                }
            }
        }
        Rectangle {
            visible: root.pwTarget !== ""
            width: col.width
            height: 36
            radius: 10
            color: "#33081c3a"
            border.width: 1
            border.color: "#66d8f2ff"
            TextInput {
                id: pwInput
                anchors.fill: parent
                anchors.margins: 10
                color: "#f2fbff"
                echoMode: TextInput.Password
                font.pixelSize: 12
                font.family: "monospace"
                verticalAlignment: TextInput.AlignVCenter
                clip: true
                onActiveFocusChanged: if (root.panel) root.panel.editing = activeFocus
                onAccepted: {
                    root.act(["connect", root.pwTarget, text])
                    text = ""
                    root.pwTarget = ""
                }
                Text {
                    visible: pwInput.text.length === 0
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Password for " + root.pwTarget + "  (Enter)"
                    color: "#7fb8d8"
                    font.pixelSize: 11
                    font.family: "monospace"
                }
            }
        }
    }
}
