.pragma library

// Convertit les événements de molette en crans entiers. Un cran de souris vaut 120 ; un pavé
// tactile envoie une suite de petites valeurs, à cumuler avant d'agir.
const NOTCH = 120;
const PAUSE_MS = 400;

/**
 * @param {{ sum: number, time: number }} state cumul conservé par l'appelant, modifié sur place
 * @param {number} delta angleDelta de l'événement
 * @param {number} now horodatage en millisecondes
 * @returns {number} nombre de crans signé, 0 tant que le seuil n'est pas atteint
 */
function consume(state, delta, now) {
    // Un geste interrompu ou inversé repart de zéro.
    if (now - state.time > PAUSE_MS || state.sum * delta < 0) state.sum = 0;
    state.time = now;
    state.sum += delta;
    const steps = Math.trunc(state.sum / NOTCH);
    state.sum -= steps * NOTCH;
    return steps + 0; // évite -0
}
