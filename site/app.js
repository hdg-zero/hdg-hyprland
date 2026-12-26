"use strict";

const $ = (id) => document.getElementById(id);

function el(tag, props = {}, ...children) {
  const node = Object.assign(document.createElement(tag), props);
  node.append(...children);
  return node;
}

// --- Bureau de démonstration ---
// Les articles de la section Applications sont la seule source : fenêtres et boutons en découlent.

const desk = $("desk"), area = $("windows");
let opened = []; // de la moins à la plus récemment active

const apps = [...document.querySelectorAll("[data-app]")].map((article) => {
  const { app: name, key, label, size } = article.dataset;
  const [width, height] = size.split("x").map(Number);
  const float = "float" in article.dataset;
  const image = el("img", { loading: "lazy", alt: `Capture de ${name}`, width, height, src: `img/${name}.webp` });
  const frame = el("div", { className: float ? "window float" : "window", hidden: true }, image);
  const button = el("button", { type: "button" }, el("img", { src: `img/${name}.svg`, alt: "" }), label);
  const app = { name, key, label, float, ratio: width / height, frame, button, site: article.querySelector(".links a").href };
  frame.addEventListener("click", () => { focus(app); draw(); });
  button.addEventListener("click", () => toggle(app));
  area.append(frame);
  $("launch").append(button);
  if ("open" in article.dataset) opened.push(app);
  return app;
});

function focus(app) {
  opened = [...opened.filter((other) => other !== app), app];
}

function close(app) {
  opened = opened.filter((other) => other !== app);
}

function toggle(app) {
  if (opened.includes(app)) close(app);
  else focus(app);
  draw();
}

/** Disposition dwindle : chaque fenêtre coupe l'espace restant dans sa plus grande dimension. */
function tile(list, x, y, w, h) {
  if (!list.length) return;
  const [app, ...rest] = list;
  if (!rest.length) return place(app, x, y, w, h);
  if (w >= h) {
    place(app, x, y, w / 2, h);
    tile(rest, x + w / 2, y, w / 2, h);
  } else {
    place(app, x, y, w, h / 2);
    tile(rest, x, y + h / 2, w, h / 2);
  }
}

function place(app, x, y, w, h) {
  Object.assign(app.frame.style, { left: `${x}px`, top: `${y}px`, width: `${w}px`, height: `${h}px` });
}

function draw() {
  const w = area.clientWidth, h = area.clientHeight, active = opened.at(-1);
  // L'ordre des tuiles reste celui de la page : changer de fenêtre active ne les déplace pas.
  tile(apps.filter((app) => !app.float && opened.includes(app)), 0, 0, w, h);
  for (const app of apps) {
    const shown = opened.includes(app);
    if (app.float) {
      const height = Math.min(h * 0.86, (w * 0.8) / app.ratio);
      place(app, (w - height * app.ratio) / 2, (h - height) / 2, height * app.ratio, height);
    }
    app.frame.hidden = !shown;
    app.frame.style.zIndex = opened.indexOf(app) + (app.float ? apps.length : 0);
    app.frame.classList.toggle("active", app === active);
    app.button.setAttribute("aria-pressed", String(shown));
  }
  const link = $("status-link");
  $("bar-title").textContent = active?.name ?? "";
  $("status").textContent = active ? `${active.label}, fenêtre active.` : "Aucune fenêtre ouverte.";
  link.hidden = !active;
  if (active) Object.assign(link, { href: active.site, textContent: `Site de ${active.name}` });
}

desk.addEventListener("keydown", (event) => {
  if (event.ctrlKey || event.altKey || event.metaKey) return;
  const key = event.key.toLowerCase();
  const app = apps.find((candidate) => candidate.key === key);
  if (app) toggle(app);
  else if (key === "c" && opened.length) { close(opened.at(-1)); draw(); }
});

new ResizeObserver(draw).observe(area);
draw();

function tick() {
  const now = new Date();
  $("bar-clock").textContent = now.toLocaleTimeString("fr-FR", { hour: "2-digit", minute: "2-digit" });
  setTimeout(tick, 60000 - (now.getTime() % 60000));
}
tick();

// --- Copie de la commande d'installation ---

$("copy").addEventListener("click", async () => {
  try {
    await navigator.clipboard.writeText($("install-cmd").textContent);
    $("copy").textContent = "Copié";
  } catch {
    $("copy").textContent = "Copie refusée";
  }
  setTimeout(() => { $("copy").textContent = "Copier"; }, 1500);
});
