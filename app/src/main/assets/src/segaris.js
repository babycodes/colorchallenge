import { LineUI } from "./line-ui.js";

const $ = (id) => document.getElementById(id);
const screen = $("gameScreen");
const exit = $("exitDialog");
const fullscreen = $("fullscreenButton");
const android = location.hostname === "appassets.androidplatform.net";

let audio;
function playMoveSound() {
  try {
    audio ||= new AudioContext();
    audio.resume().catch(() => {});
    const note = audio.createOscillator();
    const gain = audio.createGain();
    const start = audio.currentTime;
    note.frequency.value = 659;
    gain.gain.setValueAtTime(0.001, start);
    gain.gain.linearRampToValueAtTime(0.045, start + 0.012);
    gain.gain.exponentialRampToValueAtTime(0.001, start + 0.108);
    note.connect(gain);
    gain.connect(audio.destination);
    note.onended = () => {
      note.disconnect();
      gain.disconnect();
    };
    note.start(start);
    note.stop(start + 0.12);
  } catch {}
}

const game = {
  id: "one-line",
  mode: "ready",
  root: $("arcadeView"),
  onStart() {},
  onMove: playMoveSound,
  renderShell() {
    this.root.innerHTML = `<div class="arcade-hud"><div><span class="arcade-kicker">LET’S PLAY</span><strong id="arcadeStatus" role="status" aria-live="polite">Siap bermain?</strong></div><div class="arcade-hud-actions"><button data-action="mode" class="secondary-button">Pilih level</button><button data-action="pause" class="secondary-button" ${this.mode !== "playing" ? "disabled" : ""}>Jeda</button></div></div><div class="arcade-body"><div id="arcadePlay" class="arcade-play"></div><div id="arcadeOverlay" class="arcade-overlay"></div></div>`;
  },
};
const line = new LineUI(game);

function chooseLevel() {
  line.save();
  game.mode = "ready";
  game.renderShell();
  line.setup();
  $("arcadeForm").querySelector("button").focus({ preventScroll: true });
}

function pause() {
  if (game.mode !== "playing") return;
  game.mode = "paused";
  line.save();
  line.render();
  const overlay = $("arcadeOverlay");
  overlay.hidden = false;
  overlay.innerHTML = `<div class="arcade-card"><span class="arcade-kicker">TARIK NAPAS DULU</span><h2>Permainan dijeda</h2><p>Progresmu tersimpan selama jeda.</p><button data-action="resume" class="primary-button">Lanjut bermain</button><button data-action="mode" class="secondary-button">Pilih level</button></div>`;
}

function resume() {
  if (game.mode !== "paused") return;
  game.mode = "playing";
  $("arcadeOverlay").hidden = true;
  line.render();
  game.root.querySelector("#arcadePlay button:not(:disabled)")?.focus({ preventScroll: true });
}

let decision;
let resumeAfterDecision = false;
let returnFocus;

function completeDecision(action) {
  line.save();
  if (action === "mode") chooseLevel();
  else if (android) location.assign("/_native/exit");
  else chooseLevel();
}

function ask(action) {
  if (!exit.hidden) return;
  if (game.mode !== "playing" && game.mode !== "paused") {
    if (action === "mode" && game.mode === "ready") return;
    completeDecision(action);
    return;
  }
  returnFocus = document.activeElement;
  decision = action;
  resumeAfterDecision = game.mode === "playing";
  pause();
  $("exitTitle").textContent = action === "mode" ? "Kembali ke pilihan level?" : "Keluar dari SEGARIS?";
  $("exitDescription").textContent = line.progress.available
    ? "Level dan jalurmu tersimpan otomatis di perangkat ini. Kamu bisa melanjutkannya nanti."
    : "Penyimpanan aplikasi tidak tersedia. Progres ini mungkin tidak dapat dipulihkan.";
  $("confirmExit").textContent = action === "mode" ? "Pilih level" : "Keluar";
  for (const child of screen.children) if (child !== exit) child.inert = true;
  exit.hidden = false;
  $("cancelExit").focus({ preventScroll: true });
}

function closeDecision() {
  exit.hidden = true;
  for (const child of screen.children) child.inert = false;
}

function cancelDecision() {
  closeDecision();
  if (resumeAfterDecision) resume();
  if (returnFocus?.isConnected && !returnFocus.disabled)
    returnFocus.focus({ preventScroll: true });
  else if (game.mode === "paused")
    $("arcadeOverlay").querySelector("button")?.focus({ preventScroll: true });
}

game.root.addEventListener("click", (event) => {
  const button = event.target.closest("button");
  if (!button || button.disabled || !exit.hidden) return;
  const action = button.dataset.action;
  if (action === "mode") ask("mode");
  else if (action === "pause") pause();
  else if (action === "resume") resume();
  else if (button.dataset.lineAction ||
    (button.dataset.lineDot !== undefined && event.detail === 0)) line.action(button);
});

$("exitButton").addEventListener("click", () => ask("exit"));
$("cancelExit").addEventListener("click", cancelDecision);
$("confirmExit").addEventListener("click", () => {
  closeDecision();
  completeDecision(decision);
});
exit.addEventListener("keydown", (event) => {
  if (event.key === "Escape") {
    event.preventDefault();
    cancelDecision();
  } else if (event.key === "Tab") {
    event.preventDefault();
    $(document.activeElement === $("cancelExit") ? "confirmExit" : "cancelExit").focus();
  }
});

let isFullscreen = false;
function setFullscreen(active) {
  if (isFullscreen && !active) pause();
  isFullscreen = active;
  fullscreen.setAttribute("aria-pressed", String(active));
  fullscreen.setAttribute("aria-label", active ? "Keluar dari layar penuh" : "Aktifkan layar penuh");
}

fullscreen.addEventListener("click", async () => {
  if (android) location.assign("/_native/fullscreen");
  else if (document.fullscreenElement) await document.exitFullscreen().catch(() => {});
  else await screen.requestFullscreen?.().catch(() => {});
});
document.addEventListener("fullscreenchange", () => setFullscreen(Boolean(document.fullscreenElement)));
setFullscreen(false);

window.segaris = {
  back() {
    if (exit.hidden) ask("exit");
    else cancelDecision();
  },
  save: () => line.save(),
  setFullscreen,
};
chooseLevel();
