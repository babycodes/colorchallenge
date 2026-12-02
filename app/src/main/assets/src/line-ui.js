import { OneLine, LINE_LEVELS } from "./line-engine.js";
import { LineProgress } from "./line-save.js";
const $ = (id) => document.getElementById(id);
export class LineUI {
  constructor(arcade) {
    this.arcade = arcade;
    let storage;
    try {
      storage = localStorage;
    } catch {}
    this.progress = new LineProgress(storage);
    this.gesture = null;
    this.hintNode = null;
    const root = arcade.root;
    root.addEventListener("pointerdown", (event) => this.down(event));
    root.addEventListener("pointermove", (event) => this.move(event));
    for (const type of ["pointerup", "pointercancel", "lostpointercapture"])
      root.addEventListener(type, () => {
        this.gesture = null;
      });
    root.addEventListener("keydown", (event) => {
      const dot = event.target.closest("[data-line-dot]");
      if (!dot || arcade.id !== "one-line" || arcade.mode !== "playing") return;
      const offsets = {
        ArrowLeft: -1,
        ArrowRight: 1,
        ArrowUp: -this.engine.board.cols,
        ArrowDown: this.engine.board.cols,
      };
      if (!(event.key in offsets)) return;
      event.preventDefault();
      const next = Number(dot.dataset.lineDot) + offsets[event.key];
      if (this.engine.adjacent(Number(dot.dataset.lineDot), next))
        root
          .querySelector(`[data-line-dot="${next}"]`)
          ?.focus({ preventScroll: true });
    });
    window.addEventListener("pagehide", () => this.save());
  }
  get engine() {
    return this.arcade.engine;
  }
  save() {
    if (this.arcade.id === "one-line" && this.engine instanceof OneLine)
      this.progress.save(this.engine);
  }
  setup() {
    const a = this.arcade,
      saved = this.progress.load();
    this.saved = saved;
    const level = saved
      ? Math.min(LINE_LEVELS, saved.board.level + (saved.complete ? 1 : 0))
      : 1;
    $("arcadeStatus").textContent = "Satu jalur, banyak petualangan";
    a.root.querySelector('[data-action="mode"]').textContent = "Pilih level";
    $("arcadeOverlay").hidden = false;
    $("arcadeOverlay").innerHTML =
      `<form class="arcade-card arcade-setup line-setup" id="arcadeForm"><span class="arcade-kicker">HUBUNGKAN · PIKIRKAN · TAKLUKKAN</span><div class="line-brand" aria-hidden="true">●━●<br>　　┃<br>●━●</div><h2>SEGARIS</h2><p>Mulai dari ▶︎, hubungkan semua titik, dan akhiri di ★. Geser atau ketuk titik di sebelahnya. Setiap titik hanya boleh dilewati sekali.</p><div class="line-setup-chips"><span>10.000 level</span><span>♛ Bos tiap 10 level</span><span>Tanpa timer</span></div><label>Level petualangan<input id="lineLevel" type="number" min="1" max="${this.progress.unlocked}" value="${level}" required inputmode="numeric"></label><small>Terbuka sampai level ${this.progress.unlocked.toLocaleString("id-ID")}. Bos memiliki gerbang angka: lewati sesuai urutan.</small><button class="primary-button" type="submit">${saved && !saved.complete ? `Lanjutkan level ${level} · ${saved.path.length}/${saved.board.cells.length} titik` : `Main level ${level}`} →</button><p class="line-save-note">${this.progress.available ? "Level dan garis tersimpan otomatis di perangkat ini." : "Penyimpanan aplikasi tidak tersedia. Progres mungkin tidak tersimpan."}</p></form>`;
    $("arcadeForm").addEventListener("submit", (e) => {
      e.preventDefault();
      const chosen = Number($("lineLevel").value);
      if (
        !Number.isInteger(chosen) ||
        chosen < 1 ||
        chosen > this.progress.unlocked
      )
        return;
      this.start(
        chosen,
        this.saved?.board.level === chosen ? this.saved : null,
      );
    });
  }
  start(level, existing = null) {
    const a = this.arcade;
    a.engine = existing || new OneLine({ level });
    a.mode = "playing";
    this.hintNode = null;
    this.gesture = null;
    this.save();
    a.onStart("one-line");
    a.renderShell();
    a.root.querySelector('[data-action="mode"]').textContent = "Pilih level";
    $("arcadeOverlay").hidden = true;
    this.render();
    if (this.engine.complete) this.complete();
    else
      a.root
        .querySelector(
          `[data-line-dot="${this.engine.path.at(-1) ?? this.engine.board.start}"]`,
        )
        ?.focus({ preventScroll: true });
  }
  render() {
    this.gesture = null;
    const g = this.engine,
      b = g.board;
    const a = this.arcade;
    $("arcadeStatus").textContent =
      `${b.boss ? "♛ LEVEL BOS" : "LEVEL"} ${b.level} · ${g.path.length}/${b.cells.length} titik`;
    a.root.querySelector('[data-action="pause"]').disabled =
      a.mode !== "playing";
    const xy = (id) =>
      `${40 + (id % b.cols) * 80},${40 + Math.floor(id / b.cols) * 80}`;
    const rails = [];
    for (const id of b.cells)
      for (const next of [id + 1, id + b.cols])
        if (b.cells.includes(next) && g.adjacent(id, next))
          rails.push(`<path d="M${xy(id)}L${xy(next)}"/>`);
    $("arcadePlay").innerHTML =
      `<div class="line-game ${b.boss ? "line-boss" : ""}"><div class="line-topline"><span>${b.boss ? "♛ Tantangan Bos" : "✦ Petualangan Titik"}</span><strong id="lineCounter"></strong>${b.gates.length ? `<span class="line-gate-label">Gerbang ${b.gates.map((_, i) => i + 1).join(" → ")}</span>` : "<span>▶︎ Mulai · ★ Akhir</span>"}</div><div class="line-stage"><div class="line-board" style="--line-cols:${b.cols};--line-rows:${b.rows};aspect-ratio:${b.cols}/${b.rows}"><svg class="line-drawing" viewBox="0 0 ${b.cols * 80} ${b.rows * 80}" preserveAspectRatio="none" aria-hidden="true"><g class="line-rails">${rails.join("")}</g><path id="lineTrace" class="line-trace"/></svg><div class="line-dots">${Array.from({ length: b.cols * b.rows }, (_, id) => (b.cells.includes(id) ? `<button class="line-dot" data-line-dot="${id}" aria-label="${id === b.start ? "Mulai" : id === b.end ? "Akhir" : b.gates.includes(id) ? `Gerbang ${b.gates.indexOf(id) + 1}` : "Titik"}, kolom ${(id % b.cols) + 1}, baris ${Math.floor(id / b.cols) + 1}"><span>${id === b.start ? "▶︎" : id === b.end ? "★" : b.gates.includes(id) ? b.gates.indexOf(id) + 1 : ""}</span></button>` : '<span class="line-empty" aria-hidden="true"></span>')).join("")}</div></div></div><p id="lineMessage" class="line-message" role="status"></p><div class="line-tools"><button class="secondary-button" data-line-action="undo">↶ Mundur</button><button class="secondary-button" data-line-action="reset">↻ Ulang garis</button><button class="secondary-button" data-line-action="hint">✦ Petunjuk</button></div><div id="lineHelp" class="line-help" hidden></div><small id="lineSaveNotice" class="line-save-note"></small></div>`;
    this.paint();
  }
  paint() {
    const g = this.engine,
      b = g.board;
    if (!$("lineTrace")) return;
    $("lineTrace").setAttribute(
      "d",
      g.path
        .map(
          (id, i) =>
            `${i ? "L" : "M"}${40 + (id % b.cols) * 80},${40 + Math.floor(id / b.cols) * 80}`,
        )
        .join(" "),
    );
    for (const dot of this.arcade.root.querySelectorAll("[data-line-dot]")) {
      const id = Number(dot.dataset.lineDot),
        visited = g.path.includes(id);
      dot.classList.toggle("line-visited", visited);
      dot.classList.toggle("line-head", id === g.path.at(-1));
      dot.classList.toggle("line-start", id === b.start);
      dot.classList.toggle("line-end", id === b.end);
      dot.classList.toggle("line-gate", b.gates.includes(id));
      dot.classList.toggle("line-hint", id === this.hintNode);
      dot.setAttribute("aria-pressed", String(visited));
      dot.disabled = this.arcade.mode !== "playing";
    }
    $("lineCounter").textContent = `${g.path.length} / ${b.cells.length}`;
    $("lineMessage").textContent = g.message;
    $("arcadeStatus").textContent =
      `${b.boss ? "♛ LEVEL BOS" : "LEVEL"} ${b.level} · ${g.path.length}/${b.cells.length} titik`;
    this.arcade.root.querySelector('[data-line-action="undo"]').disabled =
      !g.path.length || this.arcade.mode !== "playing";
    $("lineSaveNotice").classList.toggle(
      "line-save-error",
      !this.progress.available,
    );
    $("lineSaveNotice").textContent = this.progress.available
      ? "✓ Tersimpan otomatis"
      : "Progres belum tersimpan. Penyimpanan aplikasi tidak tersedia atau penuh.";
  }
  step(id) {
    if (this.arcade.mode !== "playing") return;
    if (this.engine.step(id)) {
      this.hintNode = null;
      this.save();
      this.arcade.onMove();
      if (this.engine.complete) {
        this.paint();
        this.complete();
        return;
      }
    }
    this.paint();
  }
  action(button) {
    const action = button.dataset.lineAction;
    if (action === "next") {
      this.start(Math.min(LINE_LEVELS, this.engine.board.level + 1));
      return;
    }
    if (action === "retry") {
      this.start(
        this.engine.board.level,
        new OneLine({
          level: this.engine.board.level,
          seed: this.engine.board.seed,
        }),
      );
      return;
    }
    if (this.arcade.mode !== "playing") return;
    if (button.dataset.lineDot !== undefined) {
      this.step(Number(button.dataset.lineDot));
      return;
    }
    if (action === "undo") {
      this.engine.undo();
      this.hintNode = null;
    }
    if (action === "reset") {
      this.engine.reset();
      this.hintNode = null;
    }
    if (action === "hint") {
      this.hintNode = this.engine.hint();
      if (this.hintNode === null) {
        $("lineHelp").hidden = false;
        $("lineHelp").innerHTML =
          'Ingin jalur panduan? Garis saat ini akan diulang. <button class="secondary-button" data-line-action="guide">Mulai panduan</button><button class="secondary-button" data-line-action="cancel-guide">Tetap coba sendiri</button>';
      } else
        this.engine.message =
          "Ikuti titik dengan lingkaran putus-putus. Kamu bisa meminta petunjuk lagi.";
    }
    if (action === "guide") {
      this.engine.reset();
      this.hintNode = this.engine.hint();
      this.engine.message =
        "Mulai dari lingkaran petunjuk, lalu minta petunjuk berikutnya jika perlu.";
    }
    if (action === "cancel-guide" || action === "guide")
      $("lineHelp").hidden = true;
    this.save();
    this.paint();
  }
  complete() {
    this.gesture = null;
    this.save();
    this.arcade.mode = "ended";
    this.paint();
    this.arcade.root.querySelector('[data-action="pause"]').disabled = true;
    $("arcadeOverlay").hidden = false;
    const b = this.engine.board,
      last = b.level === LINE_LEVELS;
    $("arcadeOverlay").innerHTML =
      `<div class="arcade-card arcade-result line-result"><div class="line-victory" aria-hidden="true">${b.boss ? "♛" : "✦"}</div><span class="arcade-kicker">${b.boss ? "BOS BERHASIL DITAKLUKKAN" : "SEMUA TITIK TERHUBUNG"}</span><h2>${last ? "10.000 level ditaklukkan!" : `Level ${b.level} selesai!`}</h2><p>${last ? "Luar biasa! Kamu bisa memainkan kembali level favoritmu." : b.level % 10 === 9 ? "Berikutnya level bos! Lewati gerbang angka sesuai urutan." : "Hebat! Jalurmu lengkap. Siap tantangan berikutnya?"}</p>${last ? "" : `<button class="primary-button" data-line-action="next">${(b.level + 1) % 10 === 0 ? "♛ Hadapi bos" : "Lanjut level"} ${b.level + 1} →</button>`}<button class="secondary-button" data-line-action="retry">Ulang level ini</button><button class="secondary-button" data-action="mode">Pilih level</button><small class="line-save-note">${this.progress.available ? "Progres sudah tersimpan." : "Progres belum tersimpan. Periksa penyimpanan aplikasi."}</small></div>`;
    $("arcadeOverlay").querySelector("button")?.focus({ preventScroll: true });
  }
  down(e) {
    const dot = e.target.closest("[data-line-dot]");
    if (
      !dot ||
      e.button !== 0 ||
      !e.isPrimary ||
      this.arcade.id !== "one-line" ||
      this.arcade.mode !== "playing"
    )
      return;
    e.preventDefault();
    const board = dot.closest(".line-board");
    this.gesture = { id: e.pointerId, x: e.clientX, y: e.clientY, board };
    board.setPointerCapture(e.pointerId);
    dot.focus({ preventScroll: true });
    this.step(Number(dot.dataset.lineDot));
  }
  move(e) {
    if (
      !this.gesture ||
      this.gesture.id !== e.pointerId ||
      this.arcade.mode !== "playing"
    )
      return;
    e.preventDefault();
    const { board, x, y } = this.gesture,
      r = board.getBoundingClientRect(),
      b = this.engine.board;
    const distance = Math.hypot(e.clientX - x, e.clientY - y),
      samples = Math.min(100, Math.max(1, Math.ceil(distance / 6)));
    for (let i = 1; i <= samples; i++) {
      const cx =
        ((x + ((e.clientX - x) * i) / samples - r.left) / r.width) * b.cols;
      const cy =
        ((y + ((e.clientY - y) * i) / samples - r.top) / r.height) * b.rows;
      const col = Math.floor(cx),
        row = Math.floor(cy);
      if (
        col < 0 ||
        col >= b.cols ||
        row < 0 ||
        row >= b.rows ||
        Math.hypot(cx - col - 0.5, cy - row - 0.5) > 0.4
      )
        continue;
      const id = row * b.cols + col;
      if (
        id !== this.engine.path.at(-1) &&
        this.engine.board.cells.includes(id)
      )
        this.step(id);
    }
    if (this.gesture) {
      this.gesture.x = e.clientX;
      this.gesture.y = e.clientY;
    }
  }
}
