pragma Singleton
pragma ComponentBehavior: Bound

// Took many bits from https://github.com/caelestia-dots/shell (GPLv3)

import Quickshell
import Quickshell.Io
import QtQuick
import qs.services.network

/**
 * Network service with nmcli.
 */
Singleton {
    id: root

    property bool wifi: false
    property bool ethernet: false

    property string ethernetDevice: ""
    property string ethernetName: ""
    property string ethernetState: "unavailable" // connected, disconnected, connecting, unavailable

    property string wifiDevice: ""
    property string wifiName: ""
    property string primaryInterface: "none" // ethernet, wifi, none

    property bool wifiEnabled: false
    property bool wifiScanning: false
    property bool wifiConnecting: connectProc.running
    property bool switchingPrimary: setPrimaryProc.running
    property string connectError: ""
    property WifiAccessPoint wifiConnectTarget
    readonly property list<WifiAccessPoint> wifiNetworks: []
    readonly property WifiAccessPoint active: wifiNetworks.find(n => n.active) ?? null
    readonly property list<var> friendlyWifiNetworks: [...wifiNetworks].sort((a, b) => {
        if (a.active && !b.active)
            return -1;
        if (!a.active && b.active)
            return 1;
        return b.strength - a.strength;
    })
    property string wifiStatus: "disconnected"

    property string networkName: ""
    property int networkStrength: 0
    property string materialSymbol: {
        if (root.primaryInterface === "ethernet") {
            return "lan";
        }
        if (root.wifiEnabled && root.wifiStatus === "connected") {
            const s = root.active?.strength ?? root.networkStrength;
            if (s > 80) return "signal_wifi_4_bar";
            if (s > 60) return "network_wifi_3_bar";
            if (s > 40) return "network_wifi_2_bar";
            if (s > 20) return "network_wifi_1_bar";
            return "signal_wifi_0_bar";
        }
        if (root.ethernet) {
            return "lan";
        }
        if (root.wifiStatus === "connecting") {
            return "signal_wifi_statusbar_not_connected";
        }
        if (!root.wifiEnabled || root.wifiStatus === "disabled") {
            return "signal_wifi_off";
        }
        return "wifi_find";
    }

    // Control
    function enableWifi(enabled = true): void {
        const cmd = enabled ? "on" : "off";
        enableWifiProc.exec(["nmcli", "radio", "wifi", cmd]);
    }

    function toggleWifi(): void {
        enableWifi(!wifiEnabled);
    }

    function refreshNetworks(): void {
        if (root.wifiEnabled && !getNetworks.running) {
            getNetworks.running = true;
        }
    }

    function rescanWifi(): void {
        if (!root.wifiEnabled || rescanProcess.running)
            return;
        wifiScanning = true;
        rescanProcess.running = true;
    }

    function connectEthernet(): void {
        if (root.ethernetDevice.length === 0)
            return;
        ethActionProc.exec(["nmcli", "device", "connect", root.ethernetDevice]);
    }

    function disconnectEthernet(): void {
        if (root.ethernetDevice.length === 0)
            return;
        ethActionProc.exec(["nmcli", "device", "disconnect", root.ethernetDevice]);
    }

    function setPrimary(iface: string): void {
        if (iface !== "wifi" && iface !== "ethernet")
            return;
        setPrimaryProc.exec({
            "environment": {
                "PRIMARY": iface,
                "WIFI_DEV": root.wifiDevice,
                "ETH_DEV": root.ethernetDevice
            },
            "command": [
                "bash", "-c",
                'WIFI_CONN=$(nmcli -t -f NAME,TYPE connection show --active | awk -F: \'$2=="802-11-wireless"{print $1; exit}\'); ' +
                'ETH_CONN=$(nmcli -t -f NAME,TYPE connection show --active | awk -F: \'$2=="802-3-ethernet"{print $1; exit}\'); ' +
                'if [ "$PRIMARY" = "wifi" ]; then WM=50; EM=100; else WM=100; EM=50; fi; ' +
                'if [ -n "$WIFI_CONN" ]; then nmcli connection modify "$WIFI_CONN" ipv4.route-metric $WM ipv6.route-metric $WM && { [ -n "$WIFI_DEV" ] && nmcli device reapply "$WIFI_DEV" || nmcli connection up "$WIFI_CONN"; }; fi; ' +
                'if [ -n "$ETH_CONN" ]; then nmcli connection modify "$ETH_CONN" ipv4.route-metric $EM ipv6.route-metric $EM && { [ -n "$ETH_DEV" ] && nmcli device reapply "$ETH_DEV" || nmcli connection up "$ETH_CONN"; }; fi'
            ]
        });
    }

    function connectToWifiNetwork(accessPoint: WifiAccessPoint, password = ""): void {
        if (!accessPoint)
            return;
        root.connectError = "";
        accessPoint.askingPassword = false;
        root.wifiConnectTarget = accessPoint;
        if (password && password.length > 0) {
            connectProc.exec({
                "environment": {
                    "SSID": accessPoint.ssid,
                    "PASSWORD": password
                },
                "command": ["bash", "-c", 'nmcli dev wifi connect "$SSID" password "$PASSWORD"']
            });
        } else {
            connectProc.exec(["nmcli", "dev", "wifi", "connect", accessPoint.ssid]);
        }
    }

    function disconnectWifiNetwork(): void {
        if (active) {
            disconnectProc.exec(["nmcli", "connection", "down", active.ssid]);
        } else if (root.wifiDevice.length > 0) {
            disconnectProc.exec(["nmcli", "device", "disconnect", root.wifiDevice]);
        }
    }

    function openPublicWifiPortal(): void {
        Quickshell.execDetached(["xdg-open", "https://nmcheck.gnome.org/"]);
    }

    function changePassword(network: WifiAccessPoint, password: string, username = ""): void {
        if (!network)
            return;
        connectToWifiNetwork(network, password);
    }

    Process {
        id: enableWifiProc
        onExited: root.update()
    }

    Process {
        id: ethActionProc
        onExited: root.update()
    }

    Process {
        id: setPrimaryProc
        onExited: root.update()
    }

    Process {
        id: connectProc
        environment: ({
            LANG: "C",
            LC_ALL: "C"
        })
        stdout: SplitParser {
            onRead: line => {
                root.refreshNetworks();
            }
        }
        stderr: SplitParser {
            onRead: line => {
                const lower = line.toLowerCase();
                if (lower.includes("secrets were required") || lower.includes("no secrets") || lower.includes("password")) {
                    if (root.wifiConnectTarget) {
                        root.wifiConnectTarget.askingPassword = true;
                    }
                    root.connectError = "Password required or incorrect";
                } else if (line.trim().length > 0) {
                    root.connectError = line.trim();
                }
            }
        }
        onExited: (exitCode, exitStatus) => {
            if (root.wifiConnectTarget) {
                if (exitCode !== 0 && !root.wifiConnectTarget.askingPassword && root.wifiConnectTarget.isSecure) {
                    root.wifiConnectTarget.askingPassword = true;
                }
                if (exitCode === 0) {
                    root.connectError = "";
                }
                root.wifiConnectTarget = null;
            }
            root.update();
            root.refreshNetworks();
        }
    }

    Process {
        id: disconnectProc
        onExited: {
            root.update();
            root.refreshNetworks();
        }
    }

    Process {
        id: rescanProcess
        command: ["nmcli", "dev", "wifi", "list", "--rescan", "yes"]
        environment: ({
            LANG: "C",
            LC_ALL: "C"
        })
        onExited: {
            root.wifiScanning = false;
            root.refreshNetworks();
        }
    }

    // Status update (debounced for nmcli monitor bursts)
    Timer {
        id: updateDebounce
        interval: 250
        repeat: false
        onTriggered: root.update()
    }

    function update(): void {
        if (!statusProc.running) {
            statusProc.running = true;
        } else {
            statusProc.pendingRerun = true;
        }
        if (!wifiStatusProcess.running) {
            wifiStatusProcess.running = true;
        }
        if (!updateNetworkStrength.running) {
            updateNetworkStrength.running = true;
        }
    }

    Process {
        id: subscriber
        running: true
        command: ["nmcli", "monitor"]
        stdout: SplitParser {
            onRead: updateDebounce.restart()
        }
    }

    Process {
        id: statusProc
        property bool pendingRerun: false
        running: true
        environment: ({
            LANG: "C",
            LC_ALL: "C"
        })
        command: [
            "sh", "-c",
            "nmcli -t -f DEVICE,TYPE,STATE,CONNECTION dev status; echo '---CONN---'; nmcli -t -f CONNECTIVITY g; echo '---ROUTE---'; ip -4 route show default"
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                const sections = text.split("---ROUTE---");
                const routeLines = (sections[1] ?? "").trim().split(/\r?\n/).filter(Boolean);
                const topParts = (sections[0] ?? "").split("---CONN---");
                const devLines = (topParts[0] ?? "").trim().split(/\r?\n/).filter(Boolean);
                const connectivity = (topParts[1] ?? "").trim();

                let ethDev = "";
                let ethName = "";
                let ethState = "unavailable";
                let hasEth = false;

                let wifiDev = "";
                let wifiConn = "";
                let wifiState = "disconnected";
                let hasWifi = false;

                for (const line of devLines) {
                    const parts = line.split(":");
                    if (parts.length < 3)
                        continue;
                    const dev = parts[0];
                    const type = parts[1];
                    const state = parts[2];
                    const conn = parts.slice(3).join(":");

                    if (type === "ethernet") {
                        if (ethDev === "" || state === "connected" || (ethState === "unavailable" && state !== "unavailable")) {
                            ethDev = dev;
                            ethName = conn;
                            if (state === "connected") {
                                ethState = "connected";
                                hasEth = true;
                            } else if (state.startsWith("connecting")) {
                                ethState = "connecting";
                            } else if (state === "disconnected") {
                                ethState = "disconnected";
                            } else {
                                ethState = "unavailable";
                            }
                        }
                    } else if (type === "wifi") {
                        wifiDev = dev;
                        wifiConn = conn;
                        if (state === "connected") {
                            hasWifi = true;
                            wifiState = connectivity === "limited" ? "limited" : "connected";
                            if (connectivity === "limited") {
                                hasWifi = false;
                            }
                        } else if (state.startsWith("connecting")) {
                            wifiState = "connecting";
                        } else if (state === "unavailable") {
                            wifiState = "disabled";
                        } else {
                            wifiState = "disconnected";
                        }
                    }
                }

                let primary = "none";
                for (const rLine of routeLines) {
                    const m = rLine.match(/\bdev\s+(\S+)/);
                    if (m) {
                        const rDev = m[1];
                        if (ethDev !== "" && rDev === ethDev) {
                            primary = "ethernet";
                            break;
                        }
                        if (wifiDev !== "" && rDev === wifiDev) {
                            primary = "wifi";
                            break;
                        }
                    }
                }
                if (primary === "none") {
                    if (hasEth) primary = "ethernet";
                    else if (hasWifi) primary = "wifi";
                }

                root.ethernetDevice = ethDev;
                root.ethernetName = ethName;
                root.ethernetState = ethState;
                root.ethernet = hasEth;

                root.wifiDevice = wifiDev;
                root.wifiName = hasWifi ? wifiConn : "";
                root.wifiStatus = wifiState;
                root.wifi = hasWifi;

                root.primaryInterface = primary;
                root.networkName = primary === "ethernet"
                    ? (ethName || "Ethernet")
                    : (hasWifi ? wifiConn : "");
            }
        }
        onExited: {
            if (statusProc.pendingRerun) {
                statusProc.pendingRerun = false;
                statusProc.running = true;
            }
        }
    }

    Process {
        id: updateNetworkStrength
        running: true
        environment: ({
            LANG: "C",
            LC_ALL: "C"
        })
        command: ["sh", "-c", "nmcli -t -f IN-USE,SIGNAL dev wifi | awk -F: '$1==\"*\"{print $2; exit}'"]
        stdout: StdioCollector {
            onStreamFinished: {
                const val = parseInt(text.trim());
                root.networkStrength = isNaN(val) ? 0 : val;
            }
        }
    }

    Process {
        id: wifiStatusProcess
        command: ["nmcli", "radio", "wifi"]
        running: true
        environment: ({
            LANG: "C",
            LC_ALL: "C"
        })
        stdout: StdioCollector {
            onStreamFinished: {
                const enabled = text.trim() === "enabled";
                const changed = root.wifiEnabled !== enabled;
                root.wifiEnabled = enabled;
                if (enabled && (changed || root.wifiNetworks.length === 0)) {
                    root.refreshNetworks();
                }
            }
        }
    }

    Process {
        id: getNetworks
        running: true
        command: ["nmcli", "-g", "ACTIVE,SIGNAL,FREQ,SSID,BSSID,SECURITY", "d", "w"]
        environment: ({
            LANG: "C",
            LC_ALL: "C"
        })
        stdout: StdioCollector {
            onStreamFinished: {
                const PLACEHOLDER = "STRINGWHICHHOPEFULLYWONTBEUSED";
                const rep = new RegExp("\\\\:", "g");
                const rep2 = new RegExp(PLACEHOLDER, "g");

                const allNetworks = text.trim().split("\n").map(n => {
                    const net = n.replace(rep, PLACEHOLDER).split(":");
                    return {
                        active: net[0] === "yes",
                        strength: parseInt(net[1]) || 0,
                        frequency: parseInt(net[2]) || 0,
                        ssid: (net[3] ?? "").replace(rep2, ":"),
                        bssid: (net[4] ?? "").replace(rep2, ":"),
                        security: net[5] || ""
                    };
                }).filter(n => n.ssid && n.ssid.length > 0);

                // Group networks by SSID and prioritize connected ones
                const networkMap = new Map();
                for (const network of allNetworks) {
                    const existing = networkMap.get(network.ssid);
                    if (!existing) {
                        networkMap.set(network.ssid, network);
                    } else if (network.active && !existing.active) {
                        networkMap.set(network.ssid, network);
                    } else if (!network.active && !existing.active && network.strength > existing.strength) {
                        networkMap.set(network.ssid, network);
                    }
                }

                const wifiNetworks = Array.from(networkMap.values());
                const rNetworks = root.wifiNetworks;

                const destroyed = rNetworks.filter(rn => !wifiNetworks.find(n => n.frequency === rn.frequency && n.ssid === rn.ssid && n.bssid === rn.bssid));
                for (const network of destroyed)
                    rNetworks.splice(rNetworks.indexOf(network), 1).forEach(n => n.destroy());

                for (const network of wifiNetworks) {
                    const match = rNetworks.find(n => n.frequency === network.frequency && n.ssid === network.ssid && n.bssid === network.bssid);
                    if (match) {
                        match.lastIpcObject = network;
                    } else {
                        rNetworks.push(apComp.createObject(root, {
                            lastIpcObject: network
                        }));
                    }
                }
            }
        }
    }

    Component {
        id: apComp

        WifiAccessPoint {}
    }
}
