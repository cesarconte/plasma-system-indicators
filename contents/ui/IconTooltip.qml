/*
    SPDX-FileCopyrightText: 2026 Cesar
    SPDX-License-Identifier: GPL-2.0-or-later
*/

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

import org.kde.kirigami as Kirigami
import org.kde.plasma.components 3.0 as PlasmaComponents
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid

// Tooltip flotante por icono. El tooltip nativo del applet
// (Plasmoid.toolTip*) no llega a mostrarse cuando los hijos del panel
// capturan el hover con MouseArea, así que se usa una ventana propia
// (PlasmaCore.Dialog, la misma técnica que el menú de Command Menu):
// título = nombre del indicador, subtítulo = estado + acción.
PlasmaCore.Dialog {
    id: tipRoot

    property var launcher: null
    property var currentSlot: null

    visible: false
    hideOnWindowDeactivate: false
    location: PlasmaCore.Types.Floating
    mainItem: content

    readonly property rect availGlobalRect: {
        const screen = (launcher && launcher.screenGeometry && launcher.screenGeometry.width > 0 && launcher.screenGeometry.height > 0)
            ? launcher.screenGeometry
            : Qt.rect(0, 0, 1920, 1080);
        const avail = (launcher && launcher.availableScreenRect && launcher.availableScreenRect.width > 0 && launcher.availableScreenRect.height > 0)
            ? launcher.availableScreenRect
            : Qt.rect(0, 0, screen.width, screen.height);
        return Qt.rect(screen.x + avail.x, screen.y + avail.y, avail.width, avail.height);
    }

    function showFor(slot) {
        currentSlot = slot;
        updatePosition();
        visible = true;
        Qt.callLater(updatePosition);
    }

    function hideFor(slot) {
        if (!slot || currentSlot === slot) {
            visible = false;
            currentSlot = null;
        }
    }

    function updatePosition() {
        if (!currentSlot) {
            return;
        }
        const avail = availGlobalRect;
        const margin = Kirigami.Units.largeSpacing;
        const winW = width > 0 ? width : content.implicitWidth;
        const winH = height > 0 ? height : content.implicitHeight;
        const center = currentSlot.mapToGlobal(currentSlot.width / 2, currentSlot.height / 2);
        let px = center.x - winW / 2;
        let py = center.y + currentSlot.height / 2 + margin;

        if (Plasmoid.location === PlasmaCore.Types.BottomEdge) {
            py = center.y - currentSlot.height / 2 - winH - margin;
        } else if (Plasmoid.location === PlasmaCore.Types.LeftEdge) {
            px = center.x + currentSlot.width / 2 + margin;
            py = center.y - winH / 2;
        } else if (Plasmoid.location === PlasmaCore.Types.RightEdge) {
            px = center.x - currentSlot.width / 2 - winW - margin;
            py = center.y - winH / 2;
        }

        px = Math.max(avail.x + margin, Math.min(px, avail.x + avail.width - winW - margin));
        py = Math.max(avail.y + margin, Math.min(py, avail.y + avail.height - winH - margin));
        x = Math.round(px);
        y = Math.round(py);
    }

    onWidthChanged: if (visible) updatePosition()
    onHeightChanged: if (visible) updatePosition()

    Item {
        id: content

        implicitWidth: col.implicitWidth + Kirigami.Units.largeSpacing * 2
        implicitHeight: col.implicitHeight + Kirigami.Units.largeSpacing * 2

        ColumnLayout {
            id: col
            anchors.centerIn: parent
            spacing: Kirigami.Units.smallSpacing

            PlasmaComponents.Label {
                Layout.alignment: Qt.AlignHCenter
                text: tipRoot.currentSlot ? tipRoot.currentSlot.name : ""
                font.weight: Font.DemiBold
                horizontalAlignment: Text.AlignHCenter
            }

            PlasmaComponents.Label {
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: Math.min(340, implicitWidth)
                text: tipRoot.currentSlot ? tipRoot.currentSlot.tip : ""
                wrapMode: Text.WordWrap
                horizontalAlignment: Text.AlignHCenter
            }
        }
    }
}
