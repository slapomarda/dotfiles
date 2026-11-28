import qs.modules.common
import qs.modules.common.widgets
import qs.services
import QtQuick
import QtQuick.Layouts
import Quickshell

StyledPopup {
    id: root
    alignRight: true
    needsKeyboard: root.passwordSsid.length > 0

    property string passwordSsid: ""
    property var passwordAp: null

    Item {
        anchors.centerIn: parent
        implicitWidth: 300
        implicitHeight: columnLayout.implicitHeight

        ColumnLayout {
            id: columnLayout
            anchors.left: parent.left
            anchors.right: parent.right
            spacing: 8

        // ── Header ────────────────────────────────────────────────────
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            MaterialSymbol {
                text: Network.primaryInterface === "ethernet" ? "lan" : Network.materialSymbol
                iconSize: Appearance.font.pixelSize.larger
                color: Appearance.colors.colOnLayer1
            }

            StyledText {
                Layout.fillWidth: true
                text: Translation.tr("Network")
                font.pixelSize: Appearance.font.pixelSize.normal
                font.weight: Font.DemiBold
                color: Appearance.colors.colOnLayer1
            }

            Rectangle {
                implicitWidth: badgeText.implicitWidth + 14
                implicitHeight: 22
                radius: 11
                color: Network.primaryInterface === "none"
                    ? Appearance.colors.colLayer1
                    : Appearance.colors.colSecondaryContainer

                StyledText {
                    id: badgeText
                    anchors.centerIn: parent
                    font.pixelSize: 11
                    color: Network.primaryInterface === "none"
                        ? Appearance.colors.colOnLayer1
                        : Appearance.colors.colOnSecondaryContainer
                    text: Network.primaryInterface === "ethernet"
                        ? "Ethernet"
                        : Network.primaryInterface === "wifi"
                            ? "Wi-Fi"
                            : "Offline"
                }
            }
        }

        // ── Ethernet Card ─────────────────────────────────────────────
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: ethRow.implicitHeight + 16
            radius: Appearance.rounding.normal
            color: Appearance.colors.colLayer1
            border.width: Network.primaryInterface === "ethernet" ? 1 : 0
            border.color: Appearance.m3colors.m3primary

            RowLayout {
                id: ethRow
                anchors.fill: parent
                anchors.margins: 8
                spacing: 8

                MaterialSymbol {
                    text: "lan"
                    iconSize: 20
                    color: Network.ethernet
                        ? Appearance.m3colors.m3primary
                        : Appearance.colors.colOnLayer1
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1

                    StyledText {
                        text: Translation.tr("Ethernet")
                        font.pixelSize: 13
                        font.weight: Font.Medium
                        color: Appearance.colors.colOnLayer1
                    }

                    StyledText {
                        font.pixelSize: 11
                        color: Appearance.colors.colSubtext ?? Appearance.colors.colOnLayer1
                        opacity: 0.75
                        text: {
                            if (Network.ethernet) {
                                return Network.primaryInterface === "ethernet"
                                    ? "Connected • Primary"
                                    : "Connected";
                            }
                            if (Network.ethernetState === "connecting") return "Connecting...";
                            if (Network.ethernetState === "disconnected") return "Disconnected";
                            return "Cable unplugged";
                        }
                    }
                }

                RippleButton {
                    visible: Network.ethernet && Network.wifi && Network.primaryInterface !== "ethernet"
                    implicitHeight: 28
                    implicitWidth: 52
                    buttonRadius: Appearance.rounding.small
                    buttonText: "Use"
                    enabled: !Network.switchingPrimary
                    onClicked: Network.setPrimary("ethernet")
                }

                RippleButton {
                    visible: !Network.ethernet && Network.ethernetState === "disconnected"
                    implicitHeight: 28
                    implicitWidth: 74
                    buttonRadius: Appearance.rounding.small
                    buttonText: "Connect"
                    onClicked: Network.connectEthernet()
                }

                Rectangle {
                    visible: Network.ethernet
                    implicitWidth: 28
                    implicitHeight: 28
                    radius: Appearance.rounding.small
                    color: ethDiscMa.containsMouse ? Appearance.colors.colLayer1Hover : "transparent"

                    MaterialSymbol {
                        anchors.centerIn: parent
                        text: "link_off"
                        iconSize: 16
                        color: Appearance.colors.colOnLayer1
                    }

                    MouseArea {
                        id: ethDiscMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Network.disconnectEthernet()
                    }
                }
            }
        }

        // ── Wi-Fi Header ──────────────────────────────────────────────
        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            MaterialSymbol {
                text: "wifi"
                iconSize: 18
                color: Network.wifiEnabled
                    ? Appearance.colors.colOnLayer1
                    : Appearance.colors.colSubtext ?? Appearance.colors.colOnLayer1
            }

            StyledText {
                Layout.fillWidth: true
                text: Translation.tr("Wi-Fi")
                font.pixelSize: 13
                font.weight: Font.Medium
                color: Appearance.colors.colOnLayer1
            }

            RippleButton {
                visible: Network.wifi && Network.ethernet && Network.primaryInterface !== "wifi"
                implicitHeight: 28
                implicitWidth: 52
                buttonRadius: Appearance.rounding.small
                buttonText: "Use"
                enabled: !Network.switchingPrimary
                onClicked: Network.setPrimary("wifi")
            }

            Rectangle {
                visible: Network.wifiEnabled
                implicitWidth: 28
                implicitHeight: 28
                radius: Appearance.rounding.small
                color: rescanMa.containsMouse ? Appearance.colors.colLayer1Hover : "transparent"

                MaterialSymbol {
                    anchors.centerIn: parent
                    text: Network.wifiScanning ? "hourglass_top" : "refresh"
                    iconSize: 18
                    color: Appearance.colors.colOnLayer1
                }

                MouseArea {
                    id: rescanMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    enabled: !Network.wifiScanning
                    onClicked: Network.rescanWifi()
                }
            }

            RippleButton {
                implicitHeight: 28
                implicitWidth: 50
                buttonRadius: Appearance.rounding.small
                toggled: Network.wifiEnabled
                buttonText: Network.wifiEnabled ? "On" : "Off"
                onClicked: {
                    root.passwordSsid = "";
                    root.passwordAp = null;
                    Network.toggleWifi();
                }
            }
        }

        // ── Error message ─────────────────────────────────────────────
        StyledText {
            visible: Network.connectError.length > 0
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            font.pixelSize: 11
            color: Appearance.colors.colError
            text: Network.connectError
        }

        // ── Inline Password Prompt ────────────────────────────────────
        Rectangle {
            visible: root.passwordSsid.length > 0 && Network.wifiEnabled
            Layout.fillWidth: true
            implicitHeight: passCol.implicitHeight + 16
            radius: Appearance.rounding.normal
            color: Appearance.colors.colLayer1
            border.width: 1
            border.color: Appearance.m3colors.m3primary

            ColumnLayout {
                id: passCol
                anchors.fill: parent
                anchors.margins: 8
                spacing: 6

                StyledText {
                    Layout.fillWidth: true
                    font.pixelSize: 12
                    elide: Text.ElideRight
                    color: Appearance.colors.colOnLayer1
                    text: `Password for "${root.passwordSsid}"`
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 32
                    radius: Appearance.rounding.small
                    color: Appearance.m3colors.m3surface
                    border.width: 1
                    border.color: Appearance.colors.colLayer0Border

                    TextInput {
                        id: passInput
                        anchors.fill: parent
                        anchors.leftMargin: 8
                        anchors.rightMargin: 8
                        verticalAlignment: TextInput.AlignVCenter
                        echoMode: TextInput.Password
                        color: Appearance.colors.colOnLayer1
                        font.pixelSize: 13
                        clip: true
                        onAccepted: {
                            if (text.length > 0 && root.passwordAp) {
                                const ap = root.passwordAp;
                                const pw = text;
                                text = "";
                                root.passwordSsid = "";
                                root.passwordAp = null;
                                Network.connectToWifiNetwork(ap, pw);
                            }
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Item { Layout.fillWidth: true }

                    RippleButton {
                        implicitHeight: 28
                        implicitWidth: 68
                        buttonRadius: Appearance.rounding.small
                        buttonText: "Cancel"
                        onClicked: {
                            passInput.text = "";
                            root.passwordSsid = "";
                            root.passwordAp = null;
                        }
                    }

                    RippleButton {
                        implicitHeight: 28
                        implicitWidth: 74
                        buttonRadius: Appearance.rounding.small
                        toggled: true
                        buttonText: "Connect"
                        onClicked: {
                            if (passInput.text.length > 0 && root.passwordAp) {
                                const ap = root.passwordAp;
                                const pw = passInput.text;
                                passInput.text = "";
                                root.passwordSsid = "";
                                root.passwordAp = null;
                                Network.connectToWifiNetwork(ap, pw);
                            }
                        }
                    }
                }
            }
        }

        // ── Scrollable Wi-Fi List ─────────────────────────────────────
        Flickable {
            visible: Network.wifiEnabled
            Layout.fillWidth: true
            Layout.preferredHeight: Network.friendlyWifiNetworks.length === 0
                ? 32
                : Math.min(240, wifiListCol.implicitHeight)
            contentWidth: width
            contentHeight: wifiListCol.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            ColumnLayout {
                id: wifiListCol
                width: parent.width
                spacing: 2

                Repeater {
                    model: Network.friendlyWifiNetworks
                    delegate: Rectangle {
                        id: networkEntry
                        required property var modelData
                        readonly property bool isTarget: Network.wifiConnectTarget?.ssid === modelData.ssid
                        Layout.fillWidth: true
                        implicitHeight: 38
                        radius: Appearance.rounding.small
                        color: modelData.active
                            ? Appearance.colors.colSecondaryContainer
                            : rowMa.containsMouse
                                ? Appearance.colors.colLayer1Hover
                                : "transparent"
                        Behavior on color { ColorAnimation { duration: 100 } }

                        Connections {
                            target: networkEntry.modelData
                            function onAskingPasswordChanged() {
                                if (networkEntry.modelData.askingPassword) {
                                    root.passwordAp = networkEntry.modelData;
                                    root.passwordSsid = networkEntry.modelData.ssid;
                                    Qt.callLater(() => passInput.forceActiveFocus());
                                }
                            }
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 8
                            anchors.rightMargin: 8
                            spacing: 8

                            MaterialSymbol {
                                text: modelData.strength > 80 ? "signal_wifi_4_bar"
                                    : modelData.strength > 60 ? "network_wifi_3_bar"
                                    : modelData.strength > 40 ? "network_wifi_2_bar"
                                    : modelData.strength > 20 ? "network_wifi_1_bar"
                                    : "signal_wifi_0_bar"
                                iconSize: 18
                                color: modelData.active
                                    ? Appearance.colors.colOnSecondaryContainer
                                    : Appearance.colors.colOnLayer1
                            }

                            StyledText {
                                Layout.fillWidth: true
                                text: modelData.ssid
                                font.pixelSize: 13
                                elide: Text.ElideRight
                                color: modelData.active
                                    ? Appearance.colors.colOnSecondaryContainer
                                    : Appearance.colors.colOnLayer1
                            }

                            StyledText {
                                visible: networkEntry.isTarget && Network.wifiConnecting
                                text: "..."
                                font.pixelSize: 12
                                color: Appearance.colors.colOnLayer1
                            }

                            MaterialSymbol {
                                visible: modelData.isSecure
                                text: "lock"
                                iconSize: 14
                                color: modelData.active
                                    ? Appearance.colors.colOnSecondaryContainer
                                    : Appearance.colors.colOnLayer1
                                opacity: 0.75
                            }

                            StyledText {
                                font.pixelSize: 11
                                opacity: 0.75
                                color: modelData.active
                                    ? Appearance.colors.colOnSecondaryContainer
                                    : Appearance.colors.colOnLayer1
                                text: `${modelData.strength}%`
                            }

                            Rectangle {
                                visible: modelData.active
                                implicitWidth: 24
                                implicitHeight: 24
                                radius: 12
                                color: discMa.containsMouse ? Appearance.colors.colLayer1Hover : "transparent"

                                MaterialSymbol {
                                    anchors.centerIn: parent
                                    text: "close"
                                    iconSize: 14
                                    color: Appearance.colors.colOnSecondaryContainer
                                }

                                MouseArea {
                                    id: discMa
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Network.disconnectWifiNetwork()
                                }
                            }
                        }

                        MouseArea {
                            id: rowMa
                            anchors.fill: parent
                            anchors.rightMargin: modelData.active ? 32 : 0
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (!modelData.active) {
                                    Network.connectToWifiNetwork(modelData);
                                }
                            }
                        }
                    }
                }

                StyledText {
                    visible: Network.friendlyWifiNetworks.length === 0
                    Layout.alignment: Qt.AlignHCenter
                    text: Network.wifiScanning ? "Scanning..." : Translation.tr("No networks found")
                    font.pixelSize: 12
                    color: Appearance.colors.colOnLayer1
                    opacity: 0.75
                    Layout.topMargin: 6
                    Layout.bottomMargin: 6
                }
            }
        }

        // ── Footer Settings Button ────────────────────────────────────
        RippleButton {
            Layout.topMargin: 4
            Layout.fillWidth: true
            implicitHeight: 34
            buttonRadius: Appearance.rounding.normal
            buttonText: Translation.tr("Network settings")
            onClicked: {
                BarPopupState.closeAll();
                GlobalFocusGrab.dismiss();
                Quickshell.execDetached(["kcmshell6", "kcm_networkmanagement"]);
            }
        }
        }
    }
}
