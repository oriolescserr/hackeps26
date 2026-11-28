// Pàgina del taller: llista els vehicles i el seu informe. Es refresca sola.
const CADA_MS = 3000;
const POSICIONS = [["DE", "Davanter esq."], ["DD", "Davanter dret"], ["PE", "Posterior esq."], ["PD", "Posterior dret"]];
// Cada estat porta color, icona i paraula (es llegeix amb sol i amb daltonisme).
const ESTATS = {
  correcte: ["ok", "check", "Correcte"],
  planificar: ["plan", "clock", "Planificar"],
  canviar: ["change", "warn", "Canviar"],
  illegal: ["illegal", "cross", "Il·legal"],
  sense_dades: ["none", "tire", "Falta"],
};

const $ = (id) => document.getElementById(id);
const esc = (text) => String(text).replace(/[&<>"']/g, (c) => `&#${c.charCodeAt(0)};`);
const mm = (v) => (v == null ? "–" : `${v.toFixed(1).replace(".", ",")} mm`);
const hora = (iso) => (iso ? new Date(iso).toLocaleTimeString("ca-ES", { hour: "2-digit", minute: "2-digit" }) : "");

function xip(estat) {
  const [classe, icona, text] = ESTATS[estat] ?? ESTATS.sense_dades;
  return `<span class="chip chip--${classe}">${Rodi.icon(icona)}${text}</span>`;
}

function targeta(vehicle, informe) {
  const rodes = POSICIONS.map(([pos, nom]) => {
    const p = informe.pneumatics[pos];
    return `<div class="roda"><span class="sub">${nom}</span>
      <span class="num">${mm(p?.profunditat_minima_mm)}</span>${xip(p?.estat ?? "sense_dades")}</div>`;
  }).join("");
  const recomanacions = informe.recomanacions.map((r) => `<li>${esc(r)}</li>`).join("");
  return `<article class="card vehicle">
    <header><h2 class="title">${esc(vehicle.matricula)}</h2>${xip(informe.estat_general)}</header>
    <p class="sub">Actualitzat a les ${hora(vehicle.actualitzat)}</p>
    <div class="rodes">${rodes}</div>
    ${recomanacions ? `<ul class="recomanacions">${recomanacions}</ul>` : ""}
  </article>`;
}

async function json(url) {
  const resposta = await fetch(url);
  if (!resposta.ok) throw new Error(`${url}: ${resposta.status}`);
  return resposta.json();
}

async function refresca() {
  $("tread").classList.add("is-rolling");
  try {
    const vehicles = await json("/api/vehicles");
    const informes = await Promise.all(vehicles.map((v) => json(`/api/vehicles/${v.id}/informe`)));
    $("vehicles").innerHTML = vehicles.map((v, i) => targeta(v, informes[i])).join("");
    $("estat").className = "sub";
    $("estat").textContent = vehicles.length
      ? `${vehicles.length} vehicles · s'actualitza sol`
      : "Encara no hi ha cap vehicle. Comenceu-ne un des del mòbil.";
  } catch {
    $("estat").className = "error";
    $("estat").textContent = "No es pot llegir el servidor. Està en marxa?";
  } finally {
    $("tread").classList.remove("is-rolling");
  }
}

refresca();
setInterval(refresca, CADA_MS);
