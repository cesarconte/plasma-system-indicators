/*
    SPDX-FileCopyrightText: 2026 Cesar
    SPDX-License-Identifier: GPL-2.0-or-later
*/

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

import org.kde.kirigami as Kirigami
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid

Item {
    id: compactRoot

    property var launcher: null

    readonly property bool inPanel: Plasmoid.formFactor === PlasmaCore.Types.Horizontal
        || Plasmoid.formFactor === PlasmaCore.Types.Vertical

    visible: true
    clip: true
    Layout.minimumWidth: Kirigami.Units.iconSizes.small
    Layout.minimumHeight: Kirigami.Units.iconSizes.small
    Layout.fillHeight: inPanel && Plasmoid.formFactor === PlasmaCore.Types.Horizontal
    Layout.fillWidth: inPanel && Plasmoid.formFactor === PlasmaCore.Types.Vertical
    Layout.preferredWidth: launcher ? launcher.compactWidth : Kirigami.Units.iconSizes.small
    Layout.preferredHeight: (inPanel && Plasmoid.formFactor === PlasmaCore.Types.Vertical)
        ? (launcher ? launcher.compactWidth : Kirigami.Units.iconSizes.small)
        : Kirigami.Units.iconSizes.large

    Behavior on Layout.preferredWidth {
        NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
    }

    // Franja invisible de 8 px: con todo inactivo es la única zona de hover
    // posible.
    HoverHandler {
        id: areaHover
        onHoveredChanged: {
            if (compactRoot.launcher) {
                compactRoot.launcher.setAreaHovered(hovered);
            }
        }
    }

    Accessible.role: Accessible.Grouping
    Accessible.name: i18n("Indicadores del sistema")
    Accessible.description: launcher ? launcher.summaryText : ""

    Row {
        anchors.verticalCenter: parent.verticalCenter
        spacing: 0

        Item {
            width: (compactRoot.launcher && !compactRoot.launcher.revealed && compactRoot.launcher.activeCount === 0)
                ? compactRoot.launcher.peekWidth : 0
            height: compactRoot.height

            Behavior on width {
                NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
            }
        }

        // Orden de los indicadores.
        // Cada icono lleva su tooltip: nombre + estado + qué hace el clic.
        IndicatorSlot {
            glyph: "󰟵"
            name: i18n("Sudo sin contraseña")
            shown: launcher.cfgPwSudo && launcher.pwSudoActive
            active: launcher.pwSudoActive
            alertActive: launcher.pwSudoActive
            clickable: launcher.pwSudoActive
            tip: launcher.pwSudoActive
                ? i18n("Activo: cualquier proceso con tu sesión puede ejecutar sudo sin pedir contraseña. Es un riesgo de seguridad: haz clic para ver cómo desactivarlo.")
                : i18n("Desactivado: sudo pide tu contraseña cuando necesitas privilegios de administrador.")
            onClicked: launcher.onPwSudoClicked()
        }

        IndicatorSlot {
            glyph: ""
            name: i18n("Inicio sin contraseña")
            shown: launcher.cfgPwLogin && launcher.pwLoginActive
            active: launcher.pwLoginActive
            alertActive: launcher.pwLoginActive
            clickable: launcher.pwLoginActive
            tip: launcher.pwLoginActive
                ? i18n("Activo en %1: el equipo inicia sesión automáticamente, sin pedir contraseña. Haz clic para desactivarlo.", launcher.pwLoginDetail)
                : i18n("Desactivado: el inicio de sesión pide tu contraseña.")
            onClicked: launcher.onPwLoginClicked()
        }

        IndicatorSlot {
            glyph: "󰻂"
            name: i18n("Grabación de pantalla")
            shown: launcher.cfgRecording && (launcher.recordingActive || launcher.revealed)
            active: launcher.recordingActive
            alertActive: false
            clickable: true
            tip: launcher.recordingActive
                ? i18n("Grabando la pantalla con Spectacle. Haz clic para ir a su botón «Terminar grabación» y guardar el vídeo.")
                : i18n("Desactivada. Haz clic para grabar la pantalla con Spectacle; el vídeo se guardará en la carpeta «Videocapturas de pantalla» de tus Vídeos.")
            onClicked: launcher.onRecordingClicked()
        }

        IndicatorSlot {
            glyph: "󰢹"
            name: i18n("Sesión remota")
            shown: launcher.cfgRemote && launcher.remoteActive
            active: launcher.remoteActive
            alertActive: launcher.remoteActive
            clickable: false
            tip: launcher.remoteDetail.length > 0
                ? i18n("Alguien está conectado a este equipo: %1. Este indicador es solo informativo.", launcher.remoteDetail)
                : (launcher.remoteActive
                    ? i18n("Hay una sesión remota activa en este equipo. Este indicador es solo informativo.")
                    : i18n("Sin sesiones remotas."))
            onClicked: {}
        }

        IndicatorSlot {
            glyph: "󰢌"
            name: i18n("Recordatorios")
            shown: launcher.cfgReminder && (launcher.reminderCount > 0 || launcher.revealed)
            active: launcher.reminderCount > 0
            alertActive: false
            clickable: true
            tip: launcher.reminderCount > 0
                ? (launcher.reminderNext > 0
                    ? i18np("%1 recordatorio pendiente; el próximo sonará a las %2. Haz clic para verlos y borrarlos.",
                            "%1 recordatorios pendientes; el próximo sonará a las %2. Haz clic para verlos y borrarlos.",
                            launcher.reminderCount, launcher.reminderCount,
                            Qt.formatDateTime(new Date(launcher.reminderNext * 1000), "hh:mm"))
                    : i18np("%1 recordatorio pendiente. Haz clic para verlos y borrarlos.",
                            "%1 recordatorios pendientes. Haz clic para verlos y borrarlos.",
                            launcher.reminderCount, launcher.reminderCount))
                : i18n("Sin recordatorios pendientes. Haz clic para crear uno nuevo.")
            onClicked: launcher.onReminderClicked()
        }

        IndicatorSlot {
            glyph: "󰔎"
            name: i18n("Luz nocturna")
            shown: launcher.cfgNight && (launcher.nightActive || launcher.revealed)
            active: launcher.nightActive
            alertActive: false
            clickable: true
            tip: launcher.nightActive
                ? i18n("Activada: KWin está aplicando el filtro cálido de luz nocturna. Haz clic para desactivarla temporalmente.")
                : (launcher.nightEnabled
                    ? i18n("Desactivada: sin filtro cálido. Haz clic para activarla.")
                    : i18n("No habilitada en Preferencias del sistema (Pantalla → Luz nocturna): actívela allí para poder usar este interruptor."))
            onClicked: launcher.onNightClicked()
        }

        IndicatorSlot {
            glyph: "󰂛"
            name: i18n("No molestar")
            shown: launcher.cfgDnd && (launcher.dndActive || launcher.revealed)
            active: launcher.dndActive
            alertActive: false
            clickable: true
            tip: launcher.dndActive
                ? (launcher.dndByApplication
                    ? i18n("Activado por una aplicación: las notificaciones están silenciadas. Haz clic para volver a permitirlas.")
                    : i18n("Activado: las notificaciones están silenciadas. Haz clic para volver a permitirlas."))
                : i18n("Desactivado: las notificaciones pueden mostrarse. Haz clic para silenciarlas.")
            onClicked: launcher.onDndClicked()
        }

        IndicatorSlot {
            glyph: ""
            name: i18n("Mantener despierto")
            shown: launcher.cfgStayAwake && (launcher.stayAwakeActive || launcher.revealed)
            active: launcher.stayAwakeActive
            alertActive: false
            clickable: true
            tip: launcher.stayAwakeActive
                ? i18n("Activo: el equipo no se bloqueará ni suspenderá por inactividad mientras esté activado. Haz clic para permitir de nuevo el bloqueo por inactividad.")
                : i18n("Desactivado: el equipo puede bloquearse o suspenderse por inactividad. Haz clic para mantenerlo despierto.")
            onClicked: launcher.onStayAwakeClicked()
        }
    }

    component IndicatorSlot: Item {
        id: slotRoot

        required property string glyph
        required property string name
        required property bool shown
        required property bool active
        required property bool alertActive
        required property bool clickable
        required property string tip
        signal clicked

        implicitWidth: shown && compactRoot.launcher ? compactRoot.launcher.slotWidth : 0
        width: implicitWidth
        height: compactRoot.height
        clip: true
        activeFocusOnTab: clickable

        Behavior on width {
            NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
        }

        Text {
            anchors.centerIn: parent
            text: slotRoot.glyph
            font.family: "MesloLGS Nerd Font Mono"
            font.pixelSize: compactRoot.launcher ? Math.round(compactRoot.launcher.slotWidth * 0.72) : 13
            color: slotRoot.alertActive && slotRoot.active
                ? Kirigami.Theme.negativeTextColor
                : Kirigami.Theme.textColor
            opacity: slotRoot.active ? 1.0 : 0.45

            Behavior on opacity {
                NumberAnimation { duration: 120; easing.type: Easing.OutCubic }
            }
        }

        // Anillo de foco visible para navegación con teclado.
        Rectangle {
            anchors.fill: parent
            anchors.margins: 1
            radius: 4
            color: "transparent"
            border.color: Kirigami.Theme.focusColor
            border.width: slotRoot.clickable && slotRoot.activeFocus ? 1 : 0
        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            enabled: slotRoot.shown
            acceptedButtons: slotRoot.clickable ? Qt.LeftButton : Qt.NoButton
            cursorShape: slotRoot.clickable ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: {
                slotRoot.forceActiveFocus();
                slotRoot.clicked();
            }
            onContainsMouseChanged: {
                if (!compactRoot.launcher) {
                    return;
                }
                if (containsMouse) {
                    compactRoot.launcher.hoverIcon(slotRoot);
                    compactRoot.launcher.setAreaHovered(true);
                } else {
                    compactRoot.launcher.unhoverIcon(slotRoot);
                }
            }
        }

        Keys.onReturnPressed: event => {
            if (slotRoot.clickable) {
                event.accepted = true;
                slotRoot.clicked();
            }
        }
        Keys.onEnterPressed: event => {
            if (slotRoot.clickable) {
                event.accepted = true;
                slotRoot.clicked();
            }
        }
        Keys.onSpacePressed: event => {
            if (slotRoot.clickable) {
                event.accepted = true;
                slotRoot.clicked();
            }
        }

        // Accesibilidad: nombre con el estado para el lector de pantalla y
        // activación por «press action» además del ratón y el teclado.
        Accessible.role: slotRoot.clickable ? Accessible.Button : Accessible.StaticText
        Accessible.name: slotRoot.name + " (" + (slotRoot.active ? i18n("activado") : i18n("desactivado")) + ")"
        Accessible.description: slotRoot.tip
        Accessible.onPressAction: {
            if (slotRoot.clickable) {
                slotRoot.clicked();
            }
        }
    }
}
