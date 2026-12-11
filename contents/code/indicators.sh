#!/bin/bash
# SPDX-FileCopyrightText: 2026 Cesar
# SPDX-License-Identifier: GPL-2.0-or-later
# Backend de org.cesar.systemindicators — indicadores de estado para
# la barra superior de Plasma (alertas, grabación, recordatorios…).
# Uso: indicators.sh <comando> [args]   (salida clave=valor para el plasmoid)

STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/org.cesar.systemindicators"
DATA_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/org.cesar.systemindicators"
mkdir -p "$STATE_DIR" "$DATA_DIR"
REMINDERS="$DATA_DIR/reminders.tsv"
REC_PID_FILE="$STATE_DIR/recording.pid"
STAY_PID_FILE="$STATE_DIR/stayawake.pid"
SELF="$(readlink -f "$0")"
touch "$REMINDERS"

now_s() { date +%s; }

# --- StayAwake ---------------------------------------------------------------
stayawake_alive() {
    local pid=""
    [ -f "$STAY_PID_FILE" ] && pid="$(cat "$STAY_PID_FILE" 2>/dev/null)"
    [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null
}

stayawake_start() {
    stayawake_alive && return 0
    rm -f "$STAY_PID_FILE"
    nohup systemd-inhibit --what=idle:sleep \
        --who="Indicadores del sistema" \
        --why="Stay awake activado desde el panel" \
        sleep infinity >/dev/null 2>&1 &
    echo $! > "$STAY_PID_FILE"
}

stayawake_stop() {
    local pid=""
    [ -f "$STAY_PID_FILE" ] && pid="$(cat "$STAY_PID_FILE" 2>/dev/null)"
    [ -n "$pid" ] && kill "$pid" 2>/dev/null
    rm -f "$STAY_PID_FILE"
}

# --- ScreenRecording (Spectacle) ----------------------------------------------
recording_pid() {
    [ -f "$REC_PID_FILE" ] && cat "$REC_PID_FILE" 2>/dev/null
}

recording_active() {
    local pid
    pid="$(recording_pid)"
    [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null || return 1
    # Proceso GUI propio: su cmdline lleva «-R». Si heredó el daemon
    # «spectacle --dbus», el pid sigue vivo mientras exista la ventana.
    tr '\0' ' ' < "/proc/$pid/cmdline" 2>/dev/null | grep -q "spectacle" || return 1
    return 0
}

rec_start() {
    recording_active && return 0
    rm -f "$REC_PID_FILE"
    nohup spectacle -R screen >/dev/null 2>&1 &
    sleep 1
    local pid=""
    # Sin coincidencia consigo mismo: el patrón va entre corchetes.
    pid="$(pgrep -f "spectacle [-]R" | tail -n 1)"
    [ -z "$pid" ] && pid="$(pgrep -x spectacle | tail -n 1)"
    [ -n "$pid" ] && echo "$pid" > "$REC_PID_FILE"
}

rec_raise() {
    # Spectacle no expone parada externa: su widget flotante tiene el botón
    # «Terminar grabación». Lo activamos con un script rápido de KWin y
    # avisamos; al pulsarlo, Spectacle guarda el archivo.
    local pid script
    pid="$(recording_pid)"
    [ -n "$pid" ] || return 0
    script="$STATE_DIR/raise-spectacle.js"
    cat > "$script" <<EOF
var wins = workspace.windowList.filter(function(w) { return w.pid === $pid; });
if (wins.length > 0) {
    var t = wins[0];
    for (var i = 1; i < wins.length; i++) {
        if (wins[i].width * wins[i].height < t.width * t.height) t = wins[i];
    }
    t.activate();
}
EOF
    qdbus6 org.kde.KWin /Scripting org.kde.kwin.Scripting.loadScript "$script" "cesar-indicators-raise" >/dev/null 2>&1
    sleep 1
    qdbus6 org.kde.KWin /Scripting org.kde.kwin.Scripting.unloadScript "cesar-indicators-raise" >/dev/null 2>&1
    notify-send -a "Indicadores del sistema" "Grabación en curso" \
        "Pulsa «Terminar grabación» en el widget flotante de Spectacle para guardar el vídeo."
}

# --- Reminder ------------------------------------------------------------------
reminder_count() {
    grep -c . "$REMINDERS" 2>/dev/null || true
}

reminder_fire() {
    local epoch="$1" title="$2" tmp
    tmp="$(mktemp)"
    grep -v "^${epoch}"$'\t' "$REMINDERS" > "$tmp" 2>/dev/null || true
    mv "$tmp" "$REMINDERS"
    notify-send -a "Recordatorio" -i alarm-clock "Recordatorio" "$title"
}

reminder_add() {
    local title mins epoch when
    title="$(kdialog --title "Recordatorio" --inputbox "Texto del recordatorio:" "" 2>/dev/null)" || return 0
    [ -n "$title" ] || return 0
    title="$(printf '%s' "$title" | tr '\t\n' '  ')"
    mins="$(kdialog --title "Recordatorio" --inputbox "¿En cuántos minutos?" "10" 2>/dev/null)" || return 0
    if ! printf '%s' "$mins" | grep -qE '^[0-9]+$' || [ "$mins" -lt 1 ]; then
        notify-send -a "Recordatorio" -u critical "Minutos no válidos" "Escribe un número entero mayor que 0."
        return 0
    fi
    epoch=$(( $(now_s) + mins * 60 ))
    printf '%s\t%s\n' "$epoch" "$title" >> "$REMINDERS"
    when="$(date -d "@$epoch" '+%Y-%m-%d %H:%M:%S')"
    systemd-run --user --on-calendar="$when" --timer-property=AccuracySec=5s \
        --unit="cesar-reminder-$epoch" --description="Recordatorio: $title" \
        "$SELF" reminder-fire "$epoch" "$title" >/dev/null 2>&1
    notify-send -a "Recordatorio" -i alarm-clock "Recordatorio creado" \
        "«$title» en $mins min ($(date -d "@$epoch" '+%H:%M'))."
}

reminder_show() {
    local count text epoch title unit _
    count="$(reminder_count)"
    if [ "$count" -eq 0 ]; then
        reminder_add
        return 0
    fi
    text=""
    while IFS=$'\t' read -r epoch title; do
        [ -n "$epoch" ] || continue
        text="${text}$(date -d "@$epoch" '+%H:%M') — $title
"
    done < "$REMINDERS"
    kdialog --title "Recordatorios pendientes ($count)" --msgbox "$text" >/dev/null 2>&1
    if kdialog --title "Recordatorios" --yesno "¿Borrar todos los recordatorios pendientes?" >/dev/null 2>&1; then
        systemctl --user list-units --all --no-legend --plain 'cesar-reminder-*.timer' 2>/dev/null \
            | awk '{print $1}' | while read -r unit; do
                [ -n "$unit" ] && systemctl --user cancel "$unit" >/dev/null 2>&1
              done
        : > "$REMINDERS"
        notify-send -a "Recordatorio" "Recordatorios borrados"
    fi
}

# --- Passwordless (sudo / login sin contraseña) --------------------------------
pw_sudo_detail() {
    sudo -n true 2>/dev/null || return 1
}

pw_sudo_open() {
    local helper="$STATE_DIR/pw-sudo.sh"
    cat > "$helper" <<'EOF'
#!/bin/bash
echo "sudo sin contraseña DETECTADO (sudo -n true funciona)."
echo "Ficheros que pueden concederlo (requiere tu contraseña para verlos):"
sudo grep -R "NOPASSWD" /etc/sudoers /etc/sudoers.d/ 2>/dev/null
echo
echo "Para desactivarlo, elimina la línea NOPASSWD de ese fichero, p. ej.:"
echo "  sudo rm -i /etc/sudoers.d/<fichero>"
echo
read -rp "Pulsa Intro para cerrar… "
EOF
    chmod +x "$helper"
    konsole -e "$helper" >/dev/null 2>&1 &
}

pwlogin_files() {
    local f section user
    for f in /etc/plasmalogin.conf /etc/sddm.conf /etc/sddm.conf.d/*.conf; do
        [ -f "$f" ] || continue
        section=""
        while IFS='=' read -r k v; do
            case "$k" in
                \[*) section="$k" ;;
                User*)
                    if [ "$section" = "[Autologin]" ] && [ "$v" = "$USER" ]; then
                        echo "$f"
                        return 0
                    fi
                    ;;
            esac
        done < "$f"
    done
}

pw_login_open() {
    local f
    f="$(pwlogin_files | head -n 1)"
    if [ -n "$f" ]; then
        notify-send -a "Indicadores del sistema" "Inicio sin contraseña" \
            "Autologin para $USER en $f. Se abre el editor para desactivarlo."
        pkexec kate "$f" >/dev/null 2>&1 &
    else
        konsole -e bash -c 'echo "Autologin detectado. Revisa /etc/plasmalogin.conf o /etc/sddm.conf.d/ y elimina User= de [Autologin]."; read -rp "Pulsa Intro para cerrar… "' >/dev/null 2>&1 &
    fi
}

# --- RemoteSession -------------------------------------------------------------
remote_detail() {
    local parts="" peers svc port
    if pgrep -x krdpserver >/dev/null 2>&1; then parts="KRDP activo"; fi
    if pgrep -x krfb >/dev/null 2>&1; then
        [ -n "$parts" ] && parts="$parts · "
        parts="${parts}KRFB (VNC) activo"
    fi
    for port in 22 3389 5900; do
        case "$port" in
            22) svc="SSH" ;;
            3389) svc="RDP" ;;
            *) svc="VNC" ;;
        esac
        peers="$(ss -tn state established 2>/dev/null \
            | awk -v p=":$port\$" '$4 ~ p {sub(/:[0-9]+$/, "", $5); print $5}' | sort -u | tr '\n' ' ')"
        if [ -n "$peers" ]; then
            [ -n "$parts" ] && parts="$parts · "
            parts="${parts}${svc} desde ${peers}"
        fi
    done
    printf '%s' "$parts"
}

# --- Estados -------------------------------------------------------------------
cmd="${1:-}"

case "$cmd" in
    status-fast)
        if recording_active; then echo "recording=true"; else echo "recording=false"; fi
        if stayawake_alive; then echo "stayAwake=true"; else echo "stayAwake=false"; fi
        nl="$(qdbus6 org.kde.KWin.NightLight /org/kde/KWin/NightLight \
              org.freedesktop.DBus.Properties.Get org.kde.KWin.NightLight enabled 2>/dev/null)"
        if [ "$nl" = "true" ]; then echo "nightEnabled=true"; else echo "nightEnabled=false"; fi
        echo "reminderCount=$(reminder_count)"
        next="$(awk -F'\t' -v n="$(now_s)" '$1>=n{print $1}' "$REMINDERS" 2>/dev/null | sort -n | head -n 1)"
        echo "reminderNext=${next:-0}"
        ;;
    status-slow)
        d="$(remote_detail)"
        if [ -n "$d" ]; then
            echo "remoteActive=true"
            echo "remoteDetail=$d"
        else
            echo "remoteActive=false"
            echo "remoteDetail="
        fi
        f="$(pwlogin_files | head -n 1)"
        if [ -n "$f" ]; then
            echo "pwLoginActive=true"
            echo "pwLoginDetail=$f"
        else
            echo "pwLoginActive=false"
            echo "pwLoginDetail="
        fi
        ;;
    status-sudo)
        if pw_sudo_detail; then
            echo "pwSudoActive=true"
        else
            echo "pwSudoActive=false"
        fi
        ;;
    rec-start)  rec_start ;;
    rec-raise)  rec_raise ;;
    stayawake-start) stayawake_start ;;
    stayawake-stop)  stayawake_stop ;;
    reminder-add)    reminder_add ;;
    reminder-show)   reminder_show ;;
    reminder-fire)   reminder_fire "$2" "$3" ;;
    pw-sudo-open)    pw_sudo_open ;;
    pw-login-open)   pw_login_open ;;
    *)
        echo "Uso: $0 {status-fast|status-slow|status-sudo|rec-start|rec-raise|stayawake-start|stayawake-stop|reminder-add|reminder-show|pw-sudo-open|pw-login-open}" >&2
        exit 2
        ;;
esac
