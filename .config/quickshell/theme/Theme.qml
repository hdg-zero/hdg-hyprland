pragma Singleton
import QtQuick
import Quickshell
import "../wallpaper"

// Verre noir : jeu de tokens unique du shell (design system « Verre noir », 2026-11-04).
// Deux thèmes : Verre (translucide, flou Hyprland) et Noir mat (opaque, sans flou).
// Toutes les couleurs, dimensions et fonctions de mise en page du shell passent par ce fichier.
Singleton {
    id: root

    // --- Thème actif -------------------------------------------------------------------
    readonly property bool matte: WallpaperService.matte

    // --- Fonds et matière ----------------------------------------------------------------
    readonly property color ground: "#000000"                                   // pixels éteints
    // Barre toujours noire, opaque, dans les deux thèmes (demande du 2026-11-04).
    readonly property color bar: "#000000"
    // Verre : 64 % d'opacité, assez pour rester lisible sur un fond chargé.
    readonly property color glass: matte ? "#000000" : Qt.rgba(10 / 255, 12 / 255, 16 / 255, 0.64)
    readonly property color rim: matte ? "#1b2126" : Qt.rgba(1, 1, 1, 0.10)
    readonly property color rimHighlight: matte ? "#1b2126" : Qt.rgba(1, 1, 1, 0.28)
    readonly property color sheen: matte ? "transparent" : Qt.rgba(1, 1, 1, 0.06)
    readonly property color hover: matte ? "#0c1013" : Qt.rgba(1, 1, 1, 0.07)
    readonly property color active: matte ? "#11171c" : Qt.rgba(1, 1, 1, 0.13)
    readonly property color fillSubtle: matte ? "#000000" : Qt.rgba(1, 1, 1, 0.025)
    readonly property color fillSubtleEdge: matte ? "#1b2126" : Qt.rgba(1, 1, 1, 0.07)
    readonly property color lensEdge: matte ? "#2b333a" : Qt.rgba(1, 1, 1, 0.42)
    readonly property color dangerGlass: matte ? "#000000" : Qt.rgba(60 / 255, 14 / 255, 14 / 255, 0.46)
    // Voile derrière le panneau et le lanceur : assez léger pour ne pas déclencher le flou
    // (règle Hyprland ignore_alpha 0.4), assez sombre pour détacher la plaque.
    readonly property color scrim: Qt.rgba(0, 0, 0, 0.36)

    // --- Texte ---------------------------------------------------------------------------
    readonly property color text: matte ? "#e2e7eb" : "#eef1f4"                  // 17:1 sur noir
    readonly property color textSecondaryColor: matte ? "#9aa6b0" : Qt.rgba(235 / 255, 240 / 255, 245 / 255, 0.62)
    readonly property color textMuted: matte ? "#5d6973" : Qt.rgba(235 / 255, 240 / 255, 245 / 255, 0.38)

    // --- Accent et états ---------------------------------------------------------------
    readonly property color defaultAccent: matte ? "#8297a6" : "#9fb6c6"
    readonly property color accent: (WallpaperService.matchAccent && WallpaperService.currentAccent !== "")
        ? WallpaperService.currentAccent : defaultAccent
    readonly property color accentInk: "#0a0e11"
    readonly property color danger: matte ? "#c69292" : "#e8928c"
    readonly property color warningColor: matte ? "#bd9b7e" : "#e2bd8f"
    readonly property color successColor: matte ? "#91aa9c" : "#9fcbb0"

    function withAlpha(c, a) { return Qt.rgba(c.r, c.g, c.b, a); }

    // --- Noms historiques (29 fichiers les utilisent) -------------------------------------
    readonly property color background: glass
    readonly property color backgroundSolid: ground
    readonly property color cardBackground: fillSubtle
    readonly property color cardBackgroundSolid: ground
    readonly property color cardBackgroundHover: hover
    readonly property color glassHighlight: sheen
    readonly property color glassBorder: rim
    readonly property color glassBorderSubtle: rim
    readonly property color accentSecondary: Qt.lighter(accent, 1.12)
    readonly property color accentHover: Qt.lighter(accent, 1.08)
    readonly property color accentLight: Qt.lighter(accent, 1.3)
    readonly property color textPrimary: text
    readonly property color textSecondary: textSecondaryColor
    readonly property color textDisabled: textMuted
    readonly property color warning: warningColor
    readonly property color destructive: danger
    readonly property color success: successColor

    // --- Typographie ---------------------------------------------------------------------
    // Inter pour l'interface (essai du 2026-11-04, Manrope avant), la Nerd Font pour les
    // glyphes et les chemins.
    readonly property string fontFamily: "Inter"
    readonly property string iconFontFamily: "JetBrainsMono Nerd Font"
    readonly property string monoFontFamily: "JetBrainsMono Nerd Font"
    readonly property int fontSizeMicro: 11      // hint
    readonly property int fontSizeTiny: 12
    readonly property int fontSizeSmall: 13      // body, bar (12,5 arrondi)
    readonly property int fontSizeRegular: 14
    readonly property int fontSizeMedium: 16
    readonly property int fontSizeLarge: 18
    readonly property int fontSizeHeader: 20
    readonly property int fontSizeTitle: 24
    readonly property int fontSizeValue: 28      // value-xl
    readonly property int fontSizeEyebrow: 10

    // --- Espacements ---------------------------------------------------------------------
    readonly property int spacingXs: 4
    readonly property int spacingSm: 8
    readonly property int spacingMd: 12
    readonly property int spacingLg: 16
    readonly property int spacingXl: 22

    // --- Rayons --------------------------------------------------------------------------
    readonly property real radiusSmall: 9        // tuiles, vignettes
    readonly property real radiusMedium: 14      // recherche, groupes
    readonly property real radiusToast: 20
    readonly property real radiusLarge: 22       // popups, panneau
    readonly property real radiusXLarge: 26      // lanceur
    readonly property real radiusPill: 9999

    // --- Barres de progression ---------------------------------------------------------
    readonly property int progressBarHeight: 6
    readonly property int progressBarMiniHeight: 2

    // --- Ratios & dimensions d'écran (inchangés) -----------------------------------------
    readonly property real barHeightRatio: 0.024
    readonly property real scratchpadHeightRatio: 0.40
    readonly property int pillHeight: 20

    readonly property real moduleWidthPercentMetrics: 0.038
    readonly property real moduleWidthPercentNetwork: 0.068
    readonly property real moduleWidthPercentMpris: 0.12

    readonly property real popupWidthPercentNarrow: 0.11
    readonly property real popupWidthPercentCompact: 0.125
    readonly property real popupWidthPercentStandard: 0.14
    readonly property real popupWidthPercentWide: 0.16

    readonly property int notificationPanelWidth: 480
    readonly property int notificationToastWidth: 380

    // --- Constantes de barre et popups ---------------------------------------------------
    readonly property int taskSpacing: 6
    readonly property int popupPadding: spacingLg
    readonly property int popupMetricWidth: 300
    readonly property int popupMetricHeight: 150

    function metricWidth(width) {
        return Math.max(72, Math.round(width * moduleWidthPercentMetrics));
    }

    function networkWidth(width) {
        return Math.max(90, Math.round(width * moduleWidthPercentNetwork));
    }

    function musicWidth(width) {
        var extra = 2 * (metricWidth(width) - Math.round(width * moduleWidthPercentMetrics))
            + networkWidth(width) - Math.round(width * moduleWidthPercentNetwork);
        return Math.max(48, Math.round(width * moduleWidthPercentMpris) - extra);
    }

    function relWidth(ratio, screen) {
        var w = (screen && screen.width > 0) ? screen.width : 1920;
        return Math.round(w * ratio);
    }

    function relHeight(ratio, screen) {
        var h = (screen && screen.height > 0) ? screen.height : 1080;
        return Math.round(h * ratio);
    }

    function formatSpeed(bytesPerSec) {
        if (bytesPerSec < 1024) {
            return Math.round(bytesPerSec) + " o/s";
        } else if (bytesPerSec < 1048576) {
            return (bytesPerSec / 1024).toFixed(1) + " Ko/s";
        } else if (bytesPerSec < 1073741824) {
            return (bytesPerSec / 1048576).toFixed(1) + " Mo/s";
        } else {
            return (bytesPerSec / 1073741824).toFixed(2) + " Go/s";
        }
    }

    // --- Mouvement -----------------------------------------------------------------------
    readonly property int animDurationFast: 140      // duration-state
    readonly property int animDurationNormal: 200
    readonly property int animDurationSlow: 240      // duration-open
    readonly property int easingType: Easing.OutCubic
    readonly property int openEasingType: Easing.OutBack
    readonly property real openOvershoot: 0.8
}
