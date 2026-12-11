/*
    SPDX-FileCopyrightText: 2026 Cesar
    SPDX-License-Identifier: GPL-2.0-or-later
*/

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

import org.kde.kirigami as Kirigami
import org.kde.notificationmanager as NotificationManager
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5Support
import org.kde.plasma.plasmoid
import org.kde.plasma.private.brightnesscontrolplugin

// Indicadores de estado del sistema para la barra superior de Plasma:
// el widget va justo a la izquierda del reloj, y sus
// indicadores inactivos ocupan 0 px hasta que el ratón pasa por encima
// (aquí: sobre los activos o sobre una franja invisible de 8 px).
PlasmoidItem {
    id: root

    compactRepresentation: null
    fullRepresentation: compactRepComponent
    preferredRepresentation: fullRepresentation
    activationTogglesExpanded: false

    Plasmoid.status: PlasmaCore.Types.PassiveStatus
    Plasmoid.icon: "notifications-disabled-symbolic"
    // Tooltip por icono: al pasar el ratón sobre un icono concreto, el título
    // es su nombre y el subtítulo su estado + qué hará el clic. Sin hover
    // sobre ninguno, se muestra el resumen general del widget.
    toolTipMainText: root.hoveredSlot ? root.hoveredSlot.name : i18n("Indicadores del sistema")
    toolTipSubText: root.hoveredSlot ? root.hoveredSlot.tip : root.summaryText

    // --- Configuración (ajustes del widget) ----------------
    readonly property bool cfgAlwaysShow: Plasmoid.configuration.alwaysShow
    readonly property bool cfgPwSudo: Plasmoid.configuration.showPasswordlessSudo
    readonly property bool cfgPwLogin: Plasmoid.configuration.showPasswordlessLogin
    readonly property bool cfgRecording: Plasmoid.configuration.showScreenRecording
    readonly property bool cfgRemote: Plasmoid.configuration.showRemoteSession
    readonly property bool cfgReminder: Plasmoid.configuration.showReminder
    readonly property bool cfgNight: Plasmoid.configuration.showNightLight
    readonly property bool cfgDnd: Plasmoid.configuration.showDnd
    readonly property bool cfgStayAwake: Plasmoid.configuration.showStayAwake

    // --- Estados (backend: contents/code/indicators.sh) ----------------------
    property bool pwSudoActive: false
    property bool pwLoginActive: false
    property string pwLoginDetail: ""
    property bool recordingActive: false
    property bool remoteActive: false
    property string remoteDetail: ""
    property int reminderCount: 0
    property int reminderNext: 0
    property bool nightEnabled: false
    property bool stayAwakeActive: false

    readonly property bool nightActive: nightEnabled && !NightLightInhibitor.inhibited

    NotificationManager.Settings {
        id: notificationSettings
        live: true
    }

    readonly property bool dndActive: {
        const until = notificationSettings.notificationsInhibitedUntil;
        const timeValid = until !== undefined && until !== null && !isNaN(until.getTime()) && until.getTime() > Date.now();
        return timeValid || notificationSettings.notificationsInhibitedByApplication;
    }

    readonly property bool dndByApplication: notificationSettings.notificationsInhibitedByApplication

    // --- Revelado al hover (120 ms de retención) -------------------------------
    property bool hoverHeld: false
    // Icono bajo el ratón (su Item): el tooltip lee en vivo su `name` y su
    // `tip`, así el texto se actualiza si cambia el estado. El tooltip en sí
    // es una ventana flotante propia (IconTooltip.qml): el tooltip nativo
    // del applet no se dispara cuando los hijos capturan el hover.
    property var hoveredSlot: null
    property var pendingTipSlot: null
    property var tipDialog: null
    readonly property bool revealed: cfgAlwaysShow || hoverHeld

    Timer {
        id: hideTimer
        interval: 120
        repeat: false
        onTriggered: root.hoverHeld = false
    }

    function setAreaHovered(hovered) {
        if (hovered) {
            hideTimer.stop();
            hoverHeld = true;
        } else {
            hideTimer.restart();
        }
    }

    Timer {
        id: tipTimer
        interval: 450
        repeat: false
        onTriggered: {
            if (root.pendingTipSlot && root.tipDialog) {
                root.tipDialog.showFor(root.pendingTipSlot);
            }
        }
    }

    function hoverIcon(slot) {
        hoveredSlot = slot;
        pendingTipSlot = slot;
        if (tipDialog && tipDialog.visible) {
            // Ya visible: se reposiciona al nuevo icono sin retardo.
            tipDialog.showFor(slot);
        } else {
            tipTimer.restart();
        }
    }

    function unhoverIcon(slot) {
        if (hoveredSlot === slot) {
            hoveredSlot = null;
        }
        if (pendingTipSlot === slot) {
            pendingTipSlot = null;
        }
        tipTimer.stop();
        if (tipDialog) {
            tipDialog.hideFor(slot);
        }
    }

    function dismissTip() {
        pendingTipSlot = null;
        tipTimer.stop();
        if (tipDialog) {
            tipDialog.hideFor(null);
        }
    }

    // --- Tamaño ---------------------------------------------------------------
    readonly property real slotWidth: Math.max(14, Math.round((Plasmoid.height > 0 ? Plasmoid.height : 28) * 0.84))
    readonly property real peekWidth: 8

    function shownCount(rev) {
        let n = 0;
        // Orden por defecto de los indicadores: PasswordlessSudo, PasswordlessLogin,
        // ScreenRecording, RemoteSession, Reminder, NightLight, Dnd, StayAwake.
        // Los de alerta (sudo/login/remoto) solo ocupan sitio si están activos.
        if (cfgPwSudo && pwSudoActive) n++;
        if (cfgPwLogin && pwLoginActive) n++;
        if (cfgRecording && (recordingActive || rev)) n++;
        if (cfgRemote && remoteActive) n++;
        if (cfgReminder && (reminderCount > 0 || rev)) n++;
        if (cfgNight && (nightActive || rev)) n++;
        if (cfgDnd && (dndActive || rev)) n++;
        if (cfgStayAwake && (stayAwakeActive || rev)) n++;
        return n;
    }

    readonly property int activeCount: shownCount(false)
    readonly property real compactWidth: revealed
        ? shownCount(true) * slotWidth
        : Math.max(activeCount * slotWidth, peekWidth)

    // --- Ejecución del backend -------------------------------------------------
    readonly property string scriptPath: decodeURIComponent(Qt.resolvedUrl("../code/indicators.sh").toString().replace("file://", ""))

    P5Support.DataSource {
        id: executable
        engine: "executable"
        connectedSources: []
        onNewData: (sourceName, data) => {
            disconnectSource(sourceName);
            root.parseStatus(sourceName, String(data.stdout ?? ""));
        }
    }

    function execBackend(args) {
        executable.connectSource('"' + scriptPath + '" ' + args);
    }

    function parseStatus(sourceName, out) {
        const lines = out.split("\n");
        for (let i = 0; i < lines.length; i++) {
            const line = lines[i];
            const eq = line.indexOf("=");
            if (eq < 1) continue;
            const key = line.substring(0, eq);
            const val = line.substring(eq + 1);
            if (key === "recording") recordingActive = val === "true";
            else if (key === "stayAwake") stayAwakeActive = val === "true";
            else if (key === "nightEnabled") nightEnabled = val === "true";
            else if (key === "reminderCount") reminderCount = parseInt(val, 10) || 0;
            else if (key === "reminderNext") reminderNext = parseInt(val, 10) || 0;
            else if (key === "remoteActive") remoteActive = val === "true";
            else if (key === "remoteDetail") remoteDetail = val;
            else if (key === "pwLoginActive") pwLoginActive = val === "true";
            else if (key === "pwLoginDetail") pwLoginDetail = val;
            else if (key === "pwSudoActive") pwSudoActive = val === "true";
        }
    }

    Timer {
        interval: 2000
        repeat: true
        running: true
        onTriggered: root.execBackend("status-fast")
    }

    Timer {
        interval: 30000
        repeat: true
        running: true
        onTriggered: root.execBackend("status-slow")
    }

    Timer {
        interval: 300000
        repeat: true
        running: true
        onTriggered: root.execBackend("status-sudo")
    }

    function refreshAll() {
        execBackend("status-fast");
        execBackend("status-slow");
        execBackend("status-sudo");
    }

    // --- Acciones (clic en cada icono) ------------------------------------------
    function onPwSudoClicked() {
        dismissTip();
        if (pwSudoActive) execBackend("pw-sudo-open");
    }

    function onPwLoginClicked() {
        dismissTip();
        if (pwLoginActive) execBackend("pw-login-open");
    }

    function onRecordingClicked() {
        dismissTip();
        // Spectacle no admite parada externa sin perder el archivo: al estar
        // grabando, se activa su widget flotante para terminar guardando.
        if (recordingActive) execBackend("rec-raise");
        else execBackend("rec-start");
        Qt.callLater(refreshAll);
    }

    function onReminderClicked() {
        dismissTip();
        execBackend(reminderCount > 0 ? "reminder-show" : "reminder-add");
        Qt.callLater(refreshAll);
    }

    function onNightClicked() {
        NightLightInhibitor.toggleInhibition();
    }

    function onDndClicked() {
        if (dndActive) {
            notificationSettings.notificationsInhibitedUntil = undefined;
            notificationSettings.revokeApplicationInhibitions();
            notificationSettings.save();
        } else {
            const d = new Date();
            d.setFullYear(d.getFullYear() + 1);
            notificationSettings.notificationsInhibitedUntil = d;
            notificationSettings.save();
        }
    }

    function onStayAwakeClicked() {
        execBackend(stayAwakeActive ? "stayawake-stop" : "stayawake-start");
        Qt.callLater(refreshAll);
    }

    // --- Resumen (tooltip del applet) --------------------------------------------
    readonly property string summaryText: {
        const act = [];
        if (pwSudoActive) act.push(i18n("sudo sin contraseña"));
        if (pwLoginActive) act.push(i18n("inicio sin contraseña"));
        if (recordingActive) act.push(i18n("grabando pantalla"));
        if (remoteActive) act.push(i18n("sesión remota"));
        if (reminderCount > 0) act.push(i18np("%1 recordatorio pendiente", "%1 recordatorios pendientes", reminderCount));
        if (nightActive) act.push(i18n("luz nocturna"));
        if (dndActive) act.push(i18n("no molestar"));
        if (stayAwakeActive) act.push(i18n("mantener despierto"));
        if (act.length === 0) {
            return i18n("Sin indicadores activos — pasa el ratón para verlos");
        }
        return i18n("Activos: %1 — pasa el ratón para verlos todos", act.join(" · "));
    }

    Component {
        id: compactRepComponent
        CompactRepresentation {
            launcher: root
        }
    }

    Component {
        id: tipDialogComponent
        IconTooltip {
            launcher: root
        }
    }

    Plasmoid.contextualActions: [
        PlasmaCore.Action {
            text: i18n("Mostrar siempre los inactivos")
            checkable: true
            checked: root.cfgAlwaysShow
            onTriggered: Plasmoid.configuration.alwaysShow = !root.cfgAlwaysShow
        },
        PlasmaCore.Action {
            text: i18n("Recargar estados")
            icon.name: "view-refresh-symbolic"
            onTriggered: root.refreshAll()
        }
    ]

    Component.onCompleted: {
        tipDialog = tipDialogComponent.createObject(root);
        // StayAwake y los recordatorios sobreviven al reinicio de plasmashell
        // (proceso inhibidor en segundo plano y timers systemd de usuario).
        refreshAll();
    }
}
