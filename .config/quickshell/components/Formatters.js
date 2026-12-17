.pragma library

/**
 * Complète un entier sur deux chiffres avec un zéro initial.
 * @param {number} value
 * @returns {string}
 */
function pad2(value) {
    var n = Math.floor(Math.max(0, Number(value) || 0));
    return n < 10 ? "0" + n : String(n);
}

/**
 * Formate un temps de fonctionnement système en français lisible.
 * Exemples : "14 min", "3 h 05", "2 j 04 h 09".
 * @param {number} seconds
 * @returns {string}
 */
function formatUptime(seconds) {
    if (typeof seconds !== "number" || !isFinite(seconds) || seconds < 0) {
        return "N/A";
    }
    var totalMinutes = Math.floor(seconds / 60);
    if (totalMinutes < 60) {
        return totalMinutes + " min";
    }
    var totalHours = Math.floor(totalMinutes / 60);
    var minutes = totalMinutes % 60;
    if (totalHours < 24) {
        return totalHours + " h " + pad2(minutes);
    }
    var days = Math.floor(totalHours / 24);
    var hours = totalHours % 24;
    return days + " j " + pad2(hours) + " h " + pad2(minutes);
}

/**
 * Formate une durée restante (autonomie ou charge batterie) en français.
 * Retourne une chaîne vide si la durée est nulle ou indisponible.
 * @param {number} seconds
 * @returns {string}
 */
function formatDuration(seconds) {
    if (typeof seconds !== "number" || !isFinite(seconds) || seconds <= 0) {
        return "";
    }
    if (seconds < 60) {
        return "< 1 min";
    }
    var totalMinutes = Math.round(seconds / 60);
    if (totalMinutes < 60) {
        return totalMinutes + " min";
    }
    var hours = Math.floor(totalMinutes / 60);
    var minutes = totalMinutes % 60;
    return hours + " h " + pad2(minutes);
}

/**
 * Formate une position ou durée média MPRIS ("m:ss" ou "h:mm:ss").
 * @param {number} seconds
 * @returns {string}
 */
function formatMediaTime(seconds) {
    if (typeof seconds !== "number" || !isFinite(seconds) || seconds < 0) {
        return "0:00";
    }
    var total = Math.floor(seconds);
    var hours = Math.floor(total / 3600);
    var minutes = Math.floor((total % 3600) / 60);
    var secs = total % 60;
    if (hours > 0) {
        return hours + ":" + pad2(minutes) + ":" + pad2(secs);
    }
    return minutes + ":" + pad2(secs);
}

/**
 * Formate une puissance instantanée (UPower changeRate en watts).
 * Retourne une chaîne vide si négligeable ou invalide.
 * @param {number} watts
 * @returns {string}
 */
function formatWatts(watts) {
    if (typeof watts !== "number" || !isFinite(watts) || Math.abs(watts) < 0.05) {
        return "";
    }
    return Math.abs(watts).toFixed(1).replace(".", ",") + " W";
}

/**
 * Construit les cellules d'un mois calendrier (semaine débutant le lundi).
 * @param {number} year
 * @param {number} month Index 0..11
 * @param {number} todayYear
 * @param {number} todayMonth Index 0..11
 * @param {number} todayDay 1..31
 * @returns {Array<{day: number, isToday: boolean}>}
 */
function buildCalendarCells(year, month, todayYear, todayMonth, todayDay) {
    var firstDayOfWeek = new Date(year, month, 1).getDay();
    var offset = (firstDayOfWeek + 6) % 7;
    var daysInMonth = new Date(year, month + 1, 0).getDate();
    var isCurrentMonth = (year === todayYear && month === todayMonth);

    var cells = [];
    for (var i = 0; i < offset; i++) {
        cells.push({ day: 0, isToday: false });
    }
    for (var d = 1; d <= daysInMonth; d++) {
        cells.push({
            day: d,
            isToday: isCurrentMonth && d === todayDay
        });
    }
    return cells;
}
