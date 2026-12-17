import QtQuick
import Quickshell
import "../theme"

// Un cadre identique pour CPU, RAM, réseau, luminosité, batterie et volume.
ModulePopup {
    cardWidth: Theme.popupMetricWidth
    cardHeight: Theme.popupMetricHeight
    keepAspectRatio: true
    contentPadding: 12
    anchor.adjustment: PopupAdjustment.SlideX | PopupAdjustment.SlideY
}
