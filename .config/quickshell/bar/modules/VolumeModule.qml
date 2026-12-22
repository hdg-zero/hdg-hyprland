pragma ComponentBehavior: Bound
import QtQuick
import "../../theme"
import "../components"
import "../../components"
import "../../services"
import "../popups"

BarPillButton {
    id: root

    readonly property int volumePercent: AudioService.volumePercent
    readonly property bool isMuted: AudioService.muted

    icon: {
        if (AudioService.bluetooth) return isMuted ? "󰂲" : "󰂯";
        return AudioService.volumeGlyph(volumePercent, isMuted);
    }
    iconColor: isMuted ? Theme.danger : (volumePercent > 100 ? Theme.warning : Theme.accent)
    text: isMuted ? "Muet" : volumePercent + "%"
    textColor: isMuted ? Theme.textDisabled : Theme.textPrimary
    customPaddingH: Theme.spacingSm
    customPaddingV: 1
    description: "Volume · " + text + " · clic : sorties ; milieu : muet ; droit : pavucontrol"

    onClicked: volumeLazy.toggle()
    onMiddleClicked: AudioService.toggleMute()
    onRightClicked: AudioService.openMixer()
    onScrolled: function(steps) { AudioService.setVolumePercent(root.volumePercent + 5 * steps); }

    LazyPopup {
        id: volumeLazy
        targetWindow: root.parentWindow
        anchor: root
        openOnHover: false
        popupComponent: Component {
            VolumePopup {}
        }
    }
}
