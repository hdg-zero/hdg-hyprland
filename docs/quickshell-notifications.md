# Notifications et centre de contrôle

Serveur de notifications, toasts et centre de contrôle, dans `.config/quickshell/notifications/`. Quickshell répond lui-même sur `org.freedesktop.Notifications` : aucun autre démon de notifications ne doit tourner.

## Centre de contrôle

Il s'ouvre avec <kbd>SUPER</kbd> + <kbd>F</kbd> ou par la cloche de la barre, en haut au centre de l'écran actif. <kbd>Échap</kbd> ou un clic à l'extérieur le ferme. Sa largeur est de 480 px au plus ; sur un petit écran, son contenu défile.

| Zone | Contenu |
|:---|:---|
| Actions | Verrouiller, éteindre (deux clics en 3 s), fond d'écran et thème, profils d'écran, effacer les notifications, fermer |
| Réglages rapides | Wi-Fi, Bluetooth, Caféine, micro, audio. Clic droit sur Wi-Fi ou Bluetooth : hdg-nm ou hdg-bluetooth |
| Curseurs | Volume et luminosité, à la souris ou au clavier |
| Notifications | Groupées par application, la plus récente visible ; dépliage, suppression à l'unité, par groupe ou globale ; Ne pas déranger |
| Bloc-notes | 40 % de la hauteur de l'écran, enregistré automatiquement ; copier et tout effacer (deux clics) |

## Notifications

- Les 100 plus récentes sont conservées. Elles survivent au rechargement du shell, pas à son redémarrage.
- **Ne pas déranger** masque les toasts, sauf les alertes critiques, et continue de remplir l'historique. Son état est enregistré.
- Le texte est affiché sans mise en forme : les balises sont retirées et les entités décodées (`NotificationGroups.js`).
- Une notification sans titre ni corps est rejetée.
- Une action appelle `invoke()`, sans fermer d'office une notification résidente.

## Toasts

- En haut à droite, 380 px au plus, quatre cartes au maximum. Ils ne changent jamais de côté. Ils se placent sous une popup de la barre si elle était déjà ouverte à leur arrivée ou si un clic l'épingle ; tant qu'ils sont affichés, le survol n'ouvre pas de popup à leur emplacement.
- Durée : 6 s, 3,5 s pour une urgence faible. Une alerte critique reste jusqu'à sa fermeture.
- La jauge s'écoule à la cadence de l'écran. Le survol suspend le décompte. L'arrivée d'un autre toast ne le remet pas à zéro.
- Fermer un toast laisse la notification dans l'historique.

## Fichiers

```text
notifications/
├── NotificationService.qml       Serveur D-Bus, historique, Ne pas déranger, bloc-notes et IPC
├── NotificationGroups.js         Regroupement, dates relatives et nettoyage du texte (testé)
├── NotificationCenter.qml        Fenêtre du centre de contrôle
├── NotificationToastWindow.qml   Fenêtre des toasts et placement
├── ToastLifetime.qml             Temps restant d'un toast, indépendant de sa carte
└── components/
    ├── QuickSettings.qml         Réglages rapides
    ├── VolumeBrightnessSliders.qml
    ├── NotificationList.qml      Groupes et actions
    ├── ToastCard.qml
    ├── WallpaperPicker.qml       Fonds d'écran, Thème assorti et Noir mat
    ├── DisplayProfilePicker.qml  Étendu, interne seul, externe seul, miroir
    └── Scratchpad.qml            Bloc-notes
```

Les deux fenêtres sont créées à la demande et détruites à la fermeture. Chaque toast a une seule échéance ; sa jauge n'est animée que pendant le décompte.

## IPC

```bash
quickshell ipc call notifications toggle      # ouvrir ou fermer le centre de contrôle
quickshell ipc call notifications toggleDnd   # Ne pas déranger
quickshell ipc call notifications clear       # vider l'historique
```
