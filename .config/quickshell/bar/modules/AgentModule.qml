pragma ComponentBehavior: Bound
import QtQuick
import "../../theme"
import "../components"
import "../../components"
import "../../services"
import "../popups"

// Session de l'agent IA, visible seulement si agent-ws est configuré.
BarPillButton {
    id: root

    visible: AgentWsService.available
    description: "Session de l'agent IA"
    icon: "󰚩"
    customPaddingH: Theme.spacingSm
    customPaddingV: 1

    LazyPopup {
        id: agentLazy
        targetWindow: root.parentWindow
        anchor: root
        popupComponent: Component {
            AgentPopup {}
        }
    }

    onEntered: AgentWsService.refresh()
    onClicked: agentLazy.toggle()
    onRightClicked: agentLazy.toggle()
}
