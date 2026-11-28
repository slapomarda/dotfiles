import qs.modules.common
import qs.modules.common.widgets
import qs.services
import QtQuick
import QtQuick.Layouts
import Quickshell

StyledPopup {
    id: root
    alignRight: true

    Item {
        anchors.centerIn: parent
        implicitWidth: col.itemWidth
        implicitHeight: col.implicitHeight

        ColumnLayout {
            id: col
            anchors.left: parent.left
            anchors.right: parent.right
            spacing: 2

            readonly property real itemWidth: Math.max(195, labelNight.implicitWidth + 56)

            // ── Night Light ───────────────────────────────────────────────
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 40
                radius: Appearance.rounding.normal
                color: nightMa.containsPress
                    ? Appearance.colors.colLayer1Active
                    : Hyprsunset.temperatureActive
                        ? Appearance.colors.colSecondaryContainer
                        : nightMa.containsMouse
                            ? Appearance.colors.colLayer1Hover
                            : "transparent"
                Behavior on color { ColorAnimation { duration: 120 } }
                StyledText {
                    id: labelNight
                    anchors.left: parent.left
                    anchors.leftMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Night Light"
                    wrapMode: Text.NoWrap
                    color: Appearance.colors.colOnLayer1
                }
                MaterialSymbol {
                    id: nightIcon
                    anchors.right: parent.right
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    text: "bedtime"
                    iconSize: 20
                    color: Hyprsunset.temperatureActive
                        ? Appearance.m3colors.m3primary
                        : Appearance.colors.colOnLayer1
                }
                MouseArea {
                    id: nightMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Hyprsunset.toggleTemperature()
                }
            }

            // ── Night Light Intensity Slider (when active) ────────────────
            Item {
                visible: Hyprsunset.temperatureActive
                Layout.fillWidth: true
                implicitHeight: 32

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    spacing: 8

                    StyledSlider {
                        id: nightSlider
                        Layout.fillWidth: true
                        configuration: StyledSlider.Configuration.S
                        stopIndicatorValues: []
                        from: 0
                        to: 1
                        stepSize: 0.02
                        tooltipContent: `${Math.round(6000 - value * 4800)}K`
                        value: Math.max(0, Math.min(1, (6000 - (Config.options?.light?.night?.colorTemperature ?? 5000)) / 4800))
                        onMoved: {
                            Config.options.light.night.colorTemperature = Math.round(6000 - value * 4800);
                        }
                    }

                    StyledText {
                        Layout.alignment: Qt.AlignVCenter
                        font.pixelSize: 11
                        opacity: 0.8
                        color: Appearance.colors.colOnLayer1
                        text: `${Math.round(Config.options?.light?.night?.colorTemperature ?? 5000)}K`
                    }
                }
            }

            // ── Settings ──────────────────────────────────────────────────
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 40
                radius: Appearance.rounding.normal
                color: settingsMa.containsPress
                    ? Appearance.colors.colLayer1Active
                    : settingsMa.containsMouse
                        ? Appearance.colors.colLayer1Hover
                        : "transparent"
                Behavior on color { ColorAnimation { duration: 120 } }
                StyledText {
                    anchors.left: parent.left
                    anchors.leftMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Settings"
                    wrapMode: Text.NoWrap
                    color: Appearance.colors.colOnLayer1
                }
                MaterialSymbol {
                    id: settingsIcon
                    anchors.right: parent.right
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    text: "settings"
                    iconSize: 20
                    color: Appearance.colors.colOnLayer1
                }
                MouseArea {
                    id: settingsMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        BarPopupState.closeAll();
                        GlobalFocusGrab.dismiss();
                        Quickshell.execDetached(["qs", "-p", Quickshell.shellPath("settings.qml")]);
                    }
                }
            }

            // ── Separator ─────────────────────────────────────────────────
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 1
                color: Appearance.colors.colLayer0Border
                Layout.topMargin: 2
                Layout.bottomMargin: 2
            }

            // ── Sleep ─────────────────────────────────────────────────────
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 40
                radius: Appearance.rounding.normal
                color: sleepMa.containsPress
                    ? Appearance.colors.colLayer1Active
                    : sleepMa.containsMouse
                        ? Appearance.colors.colLayer1Hover
                        : "transparent"
                Behavior on color { ColorAnimation { duration: 120 } }
                StyledText {
                    anchors.left: parent.left
                    anchors.leftMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Sleep"
                    wrapMode: Text.NoWrap
                    color: Appearance.colors.colOnLayer1
                }
                MaterialSymbol {
                    id: sleepIcon
                    anchors.right: parent.right
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    text: "mode_standby"
                    iconSize: 20
                    color: Appearance.colors.colOnLayer1
                }
                MouseArea {
                    id: sleepMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        BarPopupState.closeAll();
                        Quickshell.execDetached(["systemctl", "suspend"]);
                    }
                }
            }

            // ── Reboot ────────────────────────────────────────────────────
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 40
                radius: Appearance.rounding.normal
                color: rebootMa.containsPress
                    ? Appearance.colors.colLayer1Active
                    : rebootMa.containsMouse
                        ? Appearance.colors.colLayer1Hover
                        : "transparent"
                Behavior on color { ColorAnimation { duration: 120 } }
                StyledText {
                    anchors.left: parent.left
                    anchors.leftMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Reboot"
                    wrapMode: Text.NoWrap
                    color: Appearance.colors.colOnLayer1
                }
                MaterialSymbol {
                    id: rebootIcon
                    anchors.right: parent.right
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    text: "restart_alt"
                    iconSize: 20
                    color: Appearance.colors.colOnLayer1
                }
                MouseArea {
                    id: rebootMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        BarPopupState.closeAll();
                        Quickshell.execDetached(["systemctl", "reboot"]);
                    }
                }
            }

            // ── Shutdown ──────────────────────────────────────────────────
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 40
                radius: Appearance.rounding.normal
                color: shutdownMa.containsPress
                    ? Appearance.colors.colLayer1Active
                    : shutdownMa.containsMouse
                        ? Appearance.colors.colLayer1Hover
                        : "transparent"
                Behavior on color { ColorAnimation { duration: 120 } }
                StyledText {
                    anchors.left: parent.left
                    anchors.leftMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Shutdown"
                    wrapMode: Text.NoWrap
                    color: Appearance.colors.colError
                }
                MaterialSymbol {
                    id: shutdownIcon
                    anchors.right: parent.right
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    text: "power_settings_new"
                    iconSize: 20
                    color: Appearance.colors.colError
                }
                MouseArea {
                    id: shutdownMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        BarPopupState.closeAll();
                        Quickshell.execDetached(["systemctl", "poweroff"]);
                    }
                }
            }
        }
    }
}
