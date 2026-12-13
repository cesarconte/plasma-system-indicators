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
    // Tooltip por icono: cada slot lleva su propio PlasmaCore.ToolTipArea
    // (ver CompactRepresentation.qml), como los subapplets de la bandeja.
    // Los toolTip* del applet se dejan vacíos a propósito: el ToolTipArea
    // del shell comparte la misma ventana de tooltip y, con textos, se la
    // disputaría. El resumen general queda en Accessible.description.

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
    // Ancho ASIGNADO en el panel: siempre el colapsado (solo activos, o la
    // franja `peek`), sin depender de `revealed`. La fila visual se ancla a
    // la derecha, junto al reloj, y al revelar crece hacia la izquierda
    // (como en Omarchy) dibujándose sobre el hueco vacío que queda a la
    // izquierda del widget (el spacer del panel): el panel no reasigna
    // anchos, así que el reloj no se desplaza ni deja su sitio centrado, y
    // el icono activo queda pegado a él. El ancho asignado solo cambia
    // cuando un indicador pasa a estar activo/inactivo de forma permanente.
    readonly property real compactWidth: Math.max(activeCount * slotWidth, peekWidth)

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
        if (pwSudoActive) execBackend("pw-sudo-open");
    }

    function onPwLoginClicked() {
        if (pwLoginActive) execBackend("pw-login-open");
    }

    function onRecordingClicked() {
        // Spectacle no admite parada externa sin perder el archivo: al estar
        // grabando, se activa su widget flotante para terminar guardando.
        if (recordingActive) execBackend("rec-raise");
        else execBackend("rec-start");
        Qt.callLater(refreshAll);
    }

    function onReminderClicked() {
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

    // --- Resumen (descripción accesible del applet) --------------------------------------------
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
        // StayAwake y los recordatorios sobreviven al reinicio de plasmashell
        // (proceso inhibidor en segundo plano y timers systemd de usuario).
        refreshAll();
    }
}
