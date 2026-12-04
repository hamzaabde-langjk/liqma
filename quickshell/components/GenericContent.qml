import QtQuick

// Page for plugins that have no native liquid page: details + the actions Omarchy gives us.
Item {
    id: root
    property var plugin
    property var store
    property var panel

    width: parent ? parent.width : 360
    implicitHeight: col.implicitHeight

    readonly property string headerTitle: plugin ? plugin.name : ""
    readonly property string headerSub: plugin ? (plugin.enabled ? "ENABLED" : "DISABLED") + "  ·  " + plugin.kinds.toUpperCase() : ""

    Column {
        id: col
        width: root.width
        spacing: 14

        Text {
            text: "DETAILS"
            color: "#bfe6fa"
            font.pixelSize: 10
            font.letterSpacing: 2
            font.family: "monospace"
        }

        Repeater {
            model: root.plugin ? [
                { k: "ID", v: root.plugin.id },
                { k: "Source", v: root.plugin.source },
                { k: "Kinds", v: root.plugin.kinds },
                { k: "State", v: root.plugin.enabled ? "enabled" : "disabled" }
            ] : []
            Item {
                required property var modelData
                width: col.width
                height: 18
                Text {
                    text: modelData.k
                    color: "#bfe6fa"
                    font.pixelSize: 12
                    font.family: "monospace"
                }
                Text {
                    anchors.right: parent.right
                    width: parent.width - 90
                    horizontalAlignment: Text.AlignRight
                    elide: Text.ElideLeft
                    text: modelData.v
                    color: "#f2fbff"
                    font.pixelSize: 12
                    font.family: "monospace"
                }
            }
        }

        Row {
            spacing: 8
            WaterToggle {
                width: (col.width - 16) / 3
                height: 40
                compact: true
                glyph: root.store && root.plugin && root.store.confirmId === root.plugin.id ? "TAP AGAIN"
                     : (root.plugin && root.plugin.enabled ? "DISABLE" : "ENABLE")
                level: root.plugin && root.plugin.enabled ? 1.0 : 0.0
                onClicked: root.store.request(root.plugin.id)
            }
            WaterToggle {
                width: (col.width - 16) / 3
                height: 40
                compact: true
                glyph: root.store && root.plugin && root.store.isPinned(root.plugin.id) ? "UNPIN" : "PIN"
                level: root.store && root.plugin && root.store.isPinned(root.plugin.id) ? 1.0 : 0.0
                onClicked: root.store.togglePin(root.plugin.id)
            }
            WaterToggle {
                width: (col.width - 16) / 3
                height: 40
                compact: true
                glyph: "OPEN ORIGINAL"
                unavailable: !(root.plugin && root.plugin.enabled && root.store && root.store.hasPanel(root.plugin))
                onClicked: root.store.openPanel(root.plugin.id)
            }
        }

        Text {
            width: col.width
            wrapMode: Text.WordWrap
            text: "This plugin has no liquid page of its own yet. Its original Omarchy panel stays untouched and opens with OPEN ORIGINAL."
            color: "#9fd2ee"
            font.pixelSize: 10
            font.family: "monospace"
        }
    }
}
