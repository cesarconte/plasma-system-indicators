/*
    SPDX-FileCopyrightText: 2026 Cesar
    SPDX-License-Identifier: GPL-2.0-or-later
*/

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts

import org.kde.kcmutils as KCM
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid

KCM.SimpleKCM {
    id: configGeneral

    property bool cfg_alwaysShow: false
    property bool cfg_showPasswordlessSudo: true
    property bool cfg_showPasswordlessLogin: true
    property bool cfg_showScreenRecording: true
    property bool cfg_showRemoteSession: true
    property bool cfg_showReminder: true
    property bool cfg_showNightLight: true
    property bool cfg_showDnd: true
    property bool cfg_showStayAwake: true

    Kirigami.FormLayout {
        anchors.left: parent.left
        anchors.right: parent.right

        QQC2.CheckBox {
            Kirigami.FormData.label: "Revelado al pasar el ratón:"
            text: "Mostrar siempre los indicadores inactivos"
            checked: configGeneral.cfg_alwaysShow
            onToggled: configGeneral.cfg_alwaysShow = checked
        }

        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Indicadores visibles"
        }

        QQC2.CheckBox {
            text: "Sudo sin contraseña (solo visible si está activo)"
            checked: configGeneral.cfg_showPasswordlessSudo
            onToggled: configGeneral.cfg_showPasswordlessSudo = checked
        }

        QQC2.CheckBox {
            text: "Inicio sin contraseña / autologin (solo visible si está activo)"
            checked: configGeneral.cfg_showPasswordlessLogin
            onToggled: configGeneral.cfg_showPasswordlessLogin = checked
        }

        QQC2.CheckBox {
            text: "Grabación de pantalla"
            checked: configGeneral.cfg_showScreenRecording
            onToggled: configGeneral.cfg_showScreenRecording = checked
        }

        QQC2.CheckBox {
            text: "Sesión remota (solo visible si está activa)"
            checked: configGeneral.cfg_showRemoteSession
            onToggled: configGeneral.cfg_showRemoteSession = checked
        }

        QQC2.CheckBox {
            text: "Recordatorios pendientes"
            checked: configGeneral.cfg_showReminder
            onToggled: configGeneral.cfg_showReminder = checked
        }

        QQC2.CheckBox {
            text: "Luz nocturna"
            checked: configGeneral.cfg_showNightLight
            onToggled: configGeneral.cfg_showNightLight = checked
        }

        QQC2.CheckBox {
            text: "No molestar"
            checked: configGeneral.cfg_showDnd
            onToggled: configGeneral.cfg_showDnd = checked
        }

        QQC2.CheckBox {
            text: "Mantener despierto"
            checked: configGeneral.cfg_showStayAwake
            onToggled: configGeneral.cfg_showStayAwake = checked
        }

        QQC2.Label {
            Kirigami.FormData.label: "Comportamiento:"
            text: "Los indicadores inactivos ocupan 0 px y aparecen atenuados al pasar el ratón sobre el widget (o su franja invisible). Los activos se ven siempre a plena opacidad; las alertas de seguridad y la sesión remota, en rojo."
            opacity: 0.8
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }
    }
}
