"use strict";
const $ = (s, r = document) => r.querySelector(s);
const still = matchMedia("(prefers-reduced-motion: reduce)").matches;

/* ---- Rotating world: 24 real in-game views per biome, 6x4 sheet of 256x200 ---- */
const sheets = {};
const sheet = name => sheets[name] ??= new Promise((ok, no) => {
  const i = new Image();
  i.onload = () => ok(i); i.onerror = no;
  i.src = `img/world/${name}.webp`;
});

function world(cv, { spin = false, label }) {
  const g = cv.getContext("2d");
  let img = null, want = 0, yaw = 2, timer = 0, visible = false, from = null;
  const draw = () => {
    if (img) g.drawImage(img, yaw % 6 * 256, (yaw / 6 | 0) * 200, 256, 200, 0, 0, 256, 200);
    cv.setAttribute("aria-valuenow", yaw * 15);
    cv.setAttribute("aria-valuetext", `${yaw * 15} degrees`);
  };
  const turn = n => { yaw = ((yaw + n) % 24 + 24) % 24; draw(); };
  const run = () => {
    clearInterval(timer);
    if (spin && visible) timer = setInterval(() => turn(1), 140);
  };
  const api = {
    get spinning() { return spin; },
    set spinning(v) { spin = v; run(); cv.dispatchEvent(new Event("spin")); },
    async show(name, text) {
      const id = ++want;
      const next = await sheet(name);
      if (id !== want) return;
      img = next; cv.setAttribute("aria-label", text); draw();
    }
  };
  Object.entries({ role: "slider", tabindex: 0, "aria-valuemin": 0, "aria-valuemax": 345, "aria-label": label }).forEach(a => cv.setAttribute(...a));
  cv.addEventListener("pointerdown", e => { from = e.clientX; cv.setPointerCapture(e.pointerId); if (spin) api.spinning = false; });
  cv.addEventListener("pointermove", e => {
    if (from === null) return;
    const step = Math.max(12, cv.clientWidth / 36), n = Math.trunc((e.clientX - from) / step);
    if (n) { turn(n); from += n * step; }
  });
  for (const t of ["pointerup", "pointercancel"]) cv.addEventListener(t, () => from = null);
  cv.addEventListener("keydown", e => {
    const d = { ArrowLeft: -1, ArrowDown: -1, ArrowRight: 1, ArrowUp: 1 }[e.key];
    if (d) { e.preventDefault(); if (spin) api.spinning = false; turn(d); }
  });
  new IntersectionObserver(([e]) => { visible = e.isIntersecting; run(); }).observe(cv);
  return api;
}

const hero = world($("#hero"), { spin: !still, label: "Rotate the Ashen Hub" });
hero.show("ashen-hub", "Rotate the Ashen Hub");
const spinBtn = $("#spin");
const syncSpin = () => { spinBtn.textContent = hero.spinning ? "Stop spin" : "Spin"; spinBtn.setAttribute("aria-pressed", hero.spinning); };
$("#hero").addEventListener("spin", syncSpin); syncSpin();
spinBtn.onclick = () => hero.spinning = !hero.spinning;

/* ---- Atlas ---- */
const BIOMES = [
  ["caldera-rim", "Caldera Rim", "Monolith-K", "Crabs", "Black rock and open magma."],
  ["sporewood", "Sporewood", "Chitin-Veil", "Stalkers", "A fungal forest that glows violet at the edges."],
  ["glass-dunes", "Glass Dunes", "Vex-Osiris", "Scorpions", "Desert roads between spires of fused sand."],
  ["aqueduct-basin", "Aqueduct Basin", "Hydro-Lith", "Drones", "The drowned waterworks under the western cliffs."],
  ["ashen-hub", "Ashen Hub", "Zorath-IX", "Hounds", "Where you land, and where it ends. The gate stays dark until all eight seals are broken."],
  ["cryo-ridge", "Cryo Ridge", "Solaris Seraph", "Golems", "Ice shelves split by a chasm you can’t cross at first."],
  ["rust-canyon", "Rust Canyon", "Ferro-Maw", "Walkers", "A dead quarry. Something is still digging."],
  ["iron-bastion", "Iron Bastion", "Archon Kraal", "Tanks", "The warlord’s fortress road."],
  ["trench-shore", "Trench Shore", "Leviathan-07", "Rays", "The last beach before deep water."]
];
const atlas = world($("#atlas"), { label: "Rotate the biome" });
const map = $("#map");
function pickBiome(i) {
  const [id, name, boss, foes, text] = BIOMES[i];
  atlas.show(id, `Rotate ${name}`);
  [...map.children].forEach((b, j) => b.setAttribute("aria-pressed", i === j));
  $("#biome").innerHTML = `<h3>${name}</h3><p>${text}</p><p><b>Patrolled by</b> ${foes.toLowerCase()}</p><p><b>Boss</b> <span class="pink">${boss}</span></p>`;
}
BIOMES.forEach(([id, name], i) => {
  const b = document.createElement("button");
  b.type = "button";
  b.innerHTML = `<img src="img/world/${id}-map.webp" width="256" height="200" loading="lazy" alt="${name}">`;
  b.onclick = () => pickBiome(i);
  map.append(b);
});
// Don't fetch the sheet until the section is near
new IntersectionObserver((e, o) => { if (e[0].isIntersecting) { o.disconnect(); pickBiome(1); } }, { rootMargin: "600px" }).observe($("#world"));

/* ---- Looping clips: play only while on screen ---- */
const clips = new IntersectionObserver(es => es.forEach(({ target: v, isIntersecting: on }) => {
  v.dataset.on = on ? "1" : "";
  if (!on) v.pause(); else if (!still) v.play().catch(() => v.controls = true);
}), { threshold: .25 });
document.querySelectorAll(".loop").forEach(v => { if (still) v.controls = true; clips.observe(v); });

/* ---- Boss select ---- */
const BOSSES = [
  ["Ferro-Maw", "Platformer", "Quarry wyrm, Rust Canyon", "A drill with a spine, loose across a two-screen quarry. Shoot the glowing tail off piece by piece, drop crane crates on what’s left, then go for the head."],
  ["Hydro-Lith", "Pipe puzzle", "Sunken conduit, Aqueduct Basin", "Its shell is solid, so stop shooting. Rotate the steam pipes from boiler to gill while it lobs acid at your cursor, and cook it from the inside."],
  ["Monolith-K", "Orb popper", "Volcanic kiln, Caldera Rim", "Aim, swap, and match three crystal orbs to crack its crown. Every few shots the ceiling slams down a row."],
  ["Chitin-Veil", "Territory slicer", "Loom queen, Sporewood", "Cut her out of her own silk, 80 percent of it, and uncover the queen underneath. She never leaves the silk that’s left, so every cut corners her a little more. Let her touch you or your line before it closes and you’re dead."],
  ["Vex-Osiris", "Ricochet sniper", "Prism archon, Glass Dunes", "Three eyes, and only one open at a time. Flip the prisms to bank your laser in. A ricochet hits three times as hard as a straight shot."],
  ["Solaris Seraph", "Bullet hell", "Orbital choir, Cryo Ridge", "A six-winged angel in an ice cathedral above the clouds. Let the bullets almost hit you. Every graze fills the choir, and a full choir sings a beam that clears the screen. The sky burns redder as she weakens."],
  ["Leviathan-07", "Boarding action", "Abyssal engine, Trench Shore", "Shoot the locks off its back while the head dives at you. Then it swallows you. Climb above the acid to wreck the turbine in its belly, go deeper, and hit the heart in the moments it opens."],
  ["Archon Kraal", "Arena shootout", "Warlord, Iron Bastion", "A war-mech in front of his own furnace. Nothing gets through until you smash both shield generators. Then come the mortars, then the rage, and then Aegis drops through the roof to help you finish it."],
  ["Zorath-IX", "Space duel", "The Unmaker, Ashen Hub", "Eight seals were holding this shut. Ship against eclipse, best of three, with gravity pulling at everything: over Vespera, over Vespera on fire, then at the edge of the Null Rift. Raise your shield at the last instant to parry."]
];
const list = $("#bosslist"), vid = $("#bossvid");
function pickBoss(i, focus) {
  const [name, genre, title, text] = BOSSES[i];
  [...list.children].forEach((li, j) => { const b = li.firstChild; b.setAttribute("aria-pressed", i === j); if (focus && i === j) b.focus(); });
  vid.poster = `img/boss${i + 1}.webp`;
  vid.src = `video/boss${i + 1}.mp4`;
  vid.setAttribute("aria-label", `${name}, ${genre.toLowerCase()} gameplay`);
  if (vid.dataset.on && !still) vid.play().catch(() => {});
  $("#bosstext").innerHTML = `<h3>${name}</h3><p class="small">${title}</p><p>${text}</p>`;
}
BOSSES.forEach(([name, genre], i) => {
  const li = document.createElement("li"), b = document.createElement("button");
  b.type = "button";
  b.innerHTML = `<span>0${i + 1} ${name}</span><span>${genre}</span>`;
  b.onclick = () => { pickBoss(i); if (innerWidth <= 860) vid.scrollIntoView({ behavior: still ? "auto" : "smooth" }); };
  b.onkeydown = e => {
    const d = { ArrowDown: 1, ArrowUp: -1 }[e.key];
    if (d) { e.preventDefault(); pickBoss((i + d + 9) % 9, true); }
  };
  li.append(b); list.append(li);
});
pickBoss(0);

/* ---- Sound test ---- */
const TRACKS = [["Overture of Ash", "Orchestral"], ["March of Iron", "Orchestral"], ["Iron Jaw Overdrive", "Hard rock"], ["Pressure Valve 303", "Acid techno"], ["Razor Silk Riot", "Skate punk"], ["Seal Broken", "Fanfare"], ["Prism-Kiln Rave", "Hyper tech"], ["Mirage 7 Angles", "Prog rock"], ["Celestial 99", "Trance"], ["Requiem Overdrive", "Speed metal"]];
const audio = new Audio();
let now = -1;
const rows = TRACKS.map(([name, genre], i) => {
  const li = document.createElement("li"), b = document.createElement("button");
  b.type = "button"; b.setAttribute("aria-pressed", false);
  b.innerHTML = `<span>${String(i + 1).padStart(2, 0)}</span><span>${name}</span><span>${genre}</span>`;
  b.onclick = () => {
    if (now === i && !audio.paused) return audio.pause();
    if (now !== i) { if (now >= 0) rows[now].style.removeProperty("--p"); now = i; audio.src = `audio/track${String(i + 1).padStart(2, 0)}.mp3`; }
    $("#trailer video").pause();
    audio.play();
  };
  li.append(b); $("#tracks").append(li);
  return b;
});
const syncAudio = () => rows.forEach((b, i) => b.setAttribute("aria-pressed", i === now && !audio.paused));
audio.onplay = audio.onpause = syncAudio;
audio.onended = () => { rows[now].style.removeProperty("--p"); if (now < 9) rows[now + 1].click(); };
audio.ontimeupdate = () => rows[now].style.setProperty("--p", audio.currentTime / (audio.duration || 1));
$("#trailer video").addEventListener("play", () => audio.pause());

/* ---- Screenshots ---- */
const zoom = $("#zoom");
document.querySelectorAll(".shots button").forEach(b => b.onclick = () => {
  const a = $("img", b), z = $("img", zoom);
  z.src = a.src; z.alt = a.alt; $("span", zoom).textContent = $("span", b).textContent;
  zoom.showModal();
});
zoom.onclick = e => { if (e.target === zoom) zoom.close(); };
