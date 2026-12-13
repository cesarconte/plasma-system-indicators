# org.cesar.systemindicators — System Indicators

Indicadores de estado del sistema para la barra superior de Plasma 6
(CachyOS): la sección que está justo a la izquierda del reloj, con iconos
que solo aparecen al pasar el ratón por encima. La fila se ancla a la
derecha, junto al reloj: el icono activo queda pegado a él y, al pasar el
ratón, los inactivos se despliegan desde ahí hacia la izquierda —como en
Omarchy— ocupando el hueco vacío a la izquierda del widget, sin cambiar su
ancho asignado ni desplazar a los vecinos (el reloj mantiene su sitio
centrado). Los inactivos se revelan atenuados (opacidad 0,45) con 120 ms de
retención; los activos se ven siempre a plena opacidad.

![Widget colapsado: solo se ve el indicador activo, a la izquierda del reloj](docs/screenshot-collapsed.png)
![Widget revelado al pasar el ratón: los cinco iconos aparecen atenuados junto al reloj](docs/screenshot-expanded.png)

## Indicadores

| # | Indicador | Glifo | En KDE hace… |
|---|-----------|-------|--------------|
| 1 | PasswordlessSudo | 󰟵 | Solo visible en rojo si `sudo -n true` funciona. Clic: abre terminal para desactivarlo en `/etc/sudoers.d`. |
| 2 | PasswordlessLogin |  | Solo visible en rojo si hay autologin (`User=` en `[Autologin]` de plasmalogin/SDDM). Clic: abre el fichero con pkexec+kate. |
| 3 | ScreenRecording | 󰻂 | Clic: graba con `spectacle -R screen`. Grabando: clic → activa el widget flotante de Spectacle («Terminar grabación») y avisa. *Spectacle no tiene parada externa que no pierda el vídeo.* |
| 4 | RemoteSession | 󰢹 | Solo visible en rojo si hay SSH/RDP/VNC establecido o KRDP/KRFB activo. Sin clic (solo informativo). |
| 5 | Reminder | 󰢌 | Cola local propia (`~/.local/share/org.cesar.systemindicators/reminders.tsv`) con timers systemd de usuario. Clic sin pendientes: crea uno (kdialog). Con pendientes: los lista y ofrece borrarlos. |
| 6 | NightLight | 󰔎 | Luz nocturna de KWin vía `NightLightInhibitor.toggleInhibition()`. |
| 7 | Dnd | 󰂛 | No molestar vía `org.kde.notificationmanager`. |
| 8 | StayAwake |  | `systemd-inhibit --what=idle:sleep` en segundo plano (pid en `~/.local/state/org.cesar.systemindicators/`). Sobrevive al reinicio de plasmashell. |

Fuente Nerd Font: MesloLGS Nerd Font Mono (los 8 codepoints de Material
Design Icons / Font Awesome utilizados están cubiertos).

## Tooltips y accesibilidad

Cada icono tiene su propio tooltip nativo de Plasma
(`PlasmaCore.ToolTipArea` por slot, por encima del slot y sin MouseArea
que le robe el hover — el mismo modelo que los subapplets de la bandeja
de sistema): aparece al pasar el ratón sobre un icono, con el **nombre
del indicador como título** y la **descripción de su estado + qué hará el
clic** como subtítulo (p. ej. «Luz nocturna — Activada: KWin está
aplicando el filtro cálido… Haz clic para desactivarla temporalmente»).
Los `toolTip*` del applet se dejan vacíos: el tooltip del shell y los de
los slots comparten la misma ventana. El clic de cada icono lo recoge un
`TapHandler` del slot, no una `MouseArea`, para no robarle el hover al
`ToolTipArea`. (Versión anterior, con el `ToolTipArea` debajo disparado
a mano con `showToolTip()`: dejaba mudos los clics del panel a la derecha
del widget, 2026-12-13.)
El texto se actualiza en vivo si cambia el estado mientras está visible, y
se oculta al salir o al hacer clic. Incluye datos útiles cuando existen:
fichero del autologin, detalle de la sesión remota (IP/servicio), nº de
recordatorios y hora del próximo.

Para lectores de pantalla y teclado, cada icono clicable es un botón
accesible (`Accessible.Button`, nombre con su estado activado/desactivado
y descripción = el mismo texto del tooltip), admite `press action` y, tras
hacer clic, gana el foco con anillo visible y acepta Intro/Espacio. El
indicador de sesión remota (no clicable) es texto estático accesible. La
descripción accesible del widget resume los indicadores activos.

## Archivos

- `contents/ui/main.qml` — estado, polls al backend, toggles, tooltip.
- `contents/ui/CompactRepresentation.qml` — los 8 iconos, el revelado al
  hover y el tooltip nativo por icono (`PlasmaCore.ToolTipArea`).
- `contents/ui/ConfigGeneral.qml` + `contents/config/main.xml` — ajustes:
  `alwaysShow` y qué indicadores mostrar.
- `contents/code/indicators.sh` — backend en shell (status-fast/slow/sudo,
  grabación, recordatorios, inhibidor). Testeable a mano:
  `indicators.sh status-fast`.

## Instalación

Requisitos: KDE Plasma 6, una fuente Nerd Font (probado con MesloLGS
Nerd Font Mono) y Spectacle para el indicador de grabación.

```bash
git clone https://github.com/cesarconte/plasma-system-indicators.git
cd plasma-system-indicators
kpackagetool6 --type Plasma/Applet -i .
```

Después, en el panel superior: clic derecho → «Añadir widgets…» → busca
**System Indicators** y arrástralo justo a la izquierda del reloj. Los
indicadores inactivos permanecerán ocultos hasta pasar el ratón por encima.

## Actualización

```bash
git pull
kpackagetool6 --type Plasma/Applet -u .
systemctl --user restart plasma-plasmashell.service
```

## Desinstalación

Quita primero el widget del panel y después:

```bash
kpackagetool6 --type Plasma/Applet -r org.cesar.systemindicators
```

## Licencia

GPL-2.0-or-later (ver `LICENSE`).
