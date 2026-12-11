# org.cesar.systemindicators — System Indicators

Indicadores de estado del sistema para la barra superior de Plasma 6
(CachyOS): la sección que está justo a la izquierda del reloj, con iconos
que solo aparecen al pasar el ratón por encima. Los inactivos ocupan 0 px
y se revelan atenuados (opacidad 0,45) con 120 ms de retención; los activos
se ven siempre a plena opacidad. Con todo inactivo queda una franja
invisible como zona de hover.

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

Cada icono tiene su propio tooltip. El tooltip nativo del applet
(`Plasmoid.toolTip*`) no llega a mostrarse cuando los hijos del panel
capturan el hover con `MouseArea`, así que se implementa una ventana
flotante propia (`contents/ui/IconTooltip.qml`, un `PlasmaCore.Dialog`):
aparece a los 450 ms de pasar el ratón sobre un icono, con el **nombre del
indicador como título** y la **descripción de su estado + qué hará el clic**
como subtítulo (p. ej. «Luz nocturna — Activada: KWin está aplicando el
filtro cálido… Haz clic para desactivarla temporalmente»). El texto se
actualiza en vivo si cambia el estado mientras está visible, cambia de
icono sin retardo al mover el ratón entre iconos, y se oculta al salir o
al hacer clic en las acciones que abren otra ventana. Incluye datos útiles
cuando existen: fichero del autologin, detalle de la sesión remota
(IP/servicio), nº de recordatorios y hora del próximo.

Para lectores de pantalla y teclado, cada icono clicable es un botón
accesible (`Accessible.Button`, nombre con su estado activado/desactivado
y descripción = el mismo texto del tooltip), admite `press action` y, tras
hacer clic, gana el foco con anillo visible y acepta Intro/Espacio. El
indicador de sesión remota (no clicable) es texto estático accesible. Sin
hover sobre ningún icono, el tooltip del widget muestra un resumen de los
indicadores activos.

## Archivos

- `contents/ui/main.qml` — estado, polls al backend, toggles, tooltip.
- `contents/ui/CompactRepresentation.qml` — los 8 iconos, revelado al hover.
- `contents/ui/IconTooltip.qml` — ventana flotante de tooltip por icono.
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
