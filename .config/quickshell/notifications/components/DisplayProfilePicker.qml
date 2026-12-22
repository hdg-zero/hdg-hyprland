pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell.Io
import "../../theme"
import "../../components"

// Sélecteur rapide des profils d'écrans (Étendu, Interne seul, Externe seul, Miroir).
// Interroge `hyprctl monitors all -j` pour détecter dynamiquement les sorties, y compris
// celles actuellement désactivées, et pilote Hyprland via `reload` + `eval hl.monitor(...)`.
ColumnLayout {
    id: root

    property var monitors: []
    property string internalName: ""
    property var externalNames: []
    property string activeMode: ""
    property bool busy: false

    spacing: Theme.spacingSm

    function sanitizeOutput(name) {
        return String(name || "").replace(/[^A-Za-z0-9_.-]/g, "");
    }

    function refresh() {
        if (!probeProc.running) {
            probeProc.running = true;
        }
    }

    function applyParsedMonitors(list) {
        root.monitors = list;
        var internal = "";
        var externals = [];
        for (let i = 0; i < list.length; i++) {
            const m = list[i];
            if (!m || !m.name) continue;
            if (!internal && /^(eDP|LVDS)-/i.test(m.name)) {
                internal = m.name;
            } else {
                externals.push(m.name);
            }
        }
        if (!internal && list.length > 0 && list[0] && list[0].name) {
            internal = list[0].name;
            externals = externals.slice(1);
        }
        root.internalName = internal;
        root.externalNames = externals;

        var intEnabled = false;
        var extEnabled = false;
        var hasMirror = false;
        for (let j = 0; j < list.length; j++) {
            const mon = list[j];
            if (!mon || !mon.name) continue;
            const enabled = !mon.disabled;
            if (mon.name === internal) {
                intEnabled = enabled;
            } else {
                if (enabled) extEnabled = true;
                if (enabled && mon.mirrorOf && mon.mirrorOf !== "none") {
                    hasMirror = true;
                }
            }
        }

        if (hasMirror) {
            root.activeMode = "mirror";
        } else if (extEnabled && !intEnabled) {
            root.activeMode = "external";
        } else if (intEnabled && !extEnabled) {
            root.activeMode = "internal";
        } else if (intEnabled && extEnabled) {
            root.activeMode = "extended";
        } else {
            root.activeMode = "";
        }
    }

    function applyMode(mode) {
        if (root.busy) return;
        if ((mode === "external" || mode === "mirror") && root.externalNames.length === 0) return;

        var cmds = ["hyprctl reload"];
        var safeInt = root.sanitizeOutput(root.internalName);

        if (mode === "internal") {
            for (let i = 0; i < root.externalNames.length; i++) {
                const extOut = root.sanitizeOutput(root.externalNames[i]);
                if (extOut) {
                    cmds.push("hyprctl eval 'hl.monitor({ output = \"" + extOut + "\", disabled = true })'");
                }
            }
        } else if (mode === "external" && safeInt) {
            cmds.push("hyprctl eval 'hl.monitor({ output = \"" + safeInt + "\", disabled = true })'");
        } else if (mode === "mirror" && safeInt) {
            for (let j = 0; j < root.externalNames.length; j++) {
                const mirrorOut = root.sanitizeOutput(root.externalNames[j]);
                if (mirrorOut) {
                    cmds.push(
                        "hyprctl eval 'hl.monitor({ output = \"" + mirrorOut
                        + "\", mode = \"preferred\", position = \"auto\", scale = 1, mirror = \""
                        + safeInt + "\" })'"
                    );
                }
            }
        }

        root.busy = true;
        applyProc.command = ["sh", "-c", cmds.join(" && ")];
        applyProc.running = true;
    }

    Process {
        id: probeProc
        command: ["hyprctl", "monitors", "all", "-j"]
        stdout: StdioCollector { id: probeOut }
        onExited: function(exitCode) {
            if (exitCode !== 0) return;
            try {
                const parsed = JSON.parse(probeOut.text || "[]");
                if (Array.isArray(parsed)) {
                    root.applyParsedMonitors(parsed);
                }
            } catch (e) {
                root.monitors = [];
            }
        }
    }

    Process {
        id: applyProc
        onExited: {
            root.busy = false;
            postRefreshTimer.restart();
        }
    }

    Timer {
        id: postRefreshTimer
        interval: 350
        repeat: false
        onTriggered: root.refresh()
    }

    Component.onCompleted: refresh()

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spacingSm

        PopupText {
            text: "ÉCRANS"
            font.pixelSize: Theme.fontSizeEyebrow
            font.weight: Font.DemiBold
            font.letterSpacing: 0.6
            color: Theme.textDisabled
        }

        Item { Layout.fillWidth: true }

        PopupText {
            text: {
                var names = [];
                if (root.internalName) names.push(root.internalName);
                for (let i = 0; i < root.externalNames.length; i++) names.push(root.externalNames[i]);
                return names.length > 0 ? names.join(" · ") : "Détection…";
            }
            font.pixelSize: 10
            color: Theme.textDisabled
        }
    }

    GridLayout {
        Layout.fillWidth: true
        columns: 2
        columnSpacing: Theme.spacingSm
        rowSpacing: Theme.spacingSm

        Repeater {
            model: [
                { id: "extended", label: "Étendu", glyph: "󰍺", needsExternal: true },
                { id: "internal", label: "Interne seul", glyph: "󰌢", needsExternal: false },
                { id: "external", label: "Externe seul", glyph: "󰍹", needsExternal: true },
                { id: "mirror", label: "Miroir", glyph: "󰌧", needsExternal: true }
            ]

            delegate: Button {
                id: modeTile
                required property var modelData
                readonly property bool isCurrent: root.activeMode === modelData.id
                readonly property bool isAvailable: !root.busy
                    && (!modelData.needsExternal || root.externalNames.length > 0)

                Layout.fillWidth: true
                implicitHeight: 42
                padding: Theme.spacingSm
                hoverEnabled: true
                enabled: isAvailable
                Accessible.role: Accessible.RadioButton
                Accessible.name: modelData.label
                Accessible.checked: isCurrent

                onClicked: root.applyMode(modeTile.modelData.id)

                background: Item {
                    Rectangle {
                        anchors.fill: parent
                        radius: Theme.radiusMedium
                        color: modeTile.down || modeTile.hovered ? Theme.hover : Theme.fillSubtle
                        border.width: 1
                        border.color: modeTile.visualFocus ? Theme.accent : Theme.fillSubtleEdge
                        Behavior on color { ColorAnimation { duration: Theme.animDurationFast } }
                    }
                    SelectionLens {
                        anchors.fill: parent
                        radius: Theme.radiusMedium
                        shown: modeTile.isCurrent
                        tint: Theme.accent
                    }
                }

                contentItem: RowLayout {
                    spacing: Theme.spacingSm
                    opacity: modeTile.enabled ? 1.0 : 0.4

                    PopupGlyph {
                        text: modeTile.modelData.glyph
                        font.pixelSize: 16
                        color: modeTile.isCurrent ? Theme.accent : Theme.textSecondary
                    }

                    PopupText {
                        Layout.fillWidth: true
                        text: modeTile.modelData.label
                        font.pixelSize: 12
                        font.weight: modeTile.isCurrent ? Font.Medium : Font.Normal
                        color: modeTile.isCurrent ? Theme.textPrimary : Theme.textSecondary
                    }
                }
            }
        }
    }
}
