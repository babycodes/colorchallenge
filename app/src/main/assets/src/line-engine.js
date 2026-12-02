export const LINE_LEVELS = 10000;
export function lineRandom(seed) {
  let state = seed >>> 0;
  return () => {
    state = (state + 0x6d2b79f5) | 0;
    let t = Math.imul(state ^ (state >>> 15), 1 | state);
    t ^= t + Math.imul(t ^ (t >>> 7), 61 | t);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}
export function makeLineLevel(level, seed) {
  if (
    !Number.isInteger(level) ||
    level < 1 ||
    level > LINE_LEVELS ||
    !Number.isInteger(seed) ||
    seed < 0 ||
    seed > 0xffffffff
  )
    throw Error("Invalid level");
  const boss = level % 10 === 0;
  const tier =
    level >= 100 ? 4 : level >= 60 ? 3 : level >= 30 ? 2 : level >= 10 ? 1 : 0;
  let cols = [3, 4, 5, 6, 6][tier],
    rows = [3, 4, 5, 6, 7][tier];
  const random = lineRandom((seed ^ Math.imul(level, 2654435761)) >>> 0);
  let solution = [];
  for (let y = 0; y < rows; y++)
    for (let x = 0; x < cols; x++)
      solution.push(y * cols + (y % 2 ? cols - 1 - x : x));
  const adjacent = (a, b) =>
    Math.abs((a % cols) - (b % cols)) +
      Math.abs(Math.floor(a / cols) - Math.floor(b / cols)) ===
    1;
  // Backbite rewires a Hamiltonian path without ever losing a cell or breaking an edge.
  for (let i = 0; i < cols * rows * 24; i++) {
    if (random() < 0.5) solution.reverse();
    const choices = solution
      .map((id, k) => (k > 1 && adjacent(id, solution[0]) ? k : -1))
      .filter((k) => k !== -1);
    if (!choices.length) continue;
    const cut = choices[Math.floor(random() * choices.length)];
    solution = solution.slice(0, cut).reverse().concat(solution.slice(cut));
  }
  const ratio = boss
    ? 1
    : Math.min(0.97, 0.66 + (level % 10) * 0.025 + tier * 0.025);
  const count = Math.max(5, Math.floor(cols * rows * ratio));
  const offset = Math.floor(random() * (solution.length - count + 1));
  solution = solution.slice(offset, offset + count);
  if (random() < 0.5) solution.reverse();
  // Trim empty border rows/columns so an irregular constellation stays centred.
  const oldCols = cols,
    xs = solution.map((id) => id % cols),
    ys = solution.map((id) => Math.floor(id / cols));
  const left = Math.min(...xs),
    top = Math.min(...ys);
  cols = Math.max(...xs) - left + 1;
  rows = Math.max(...ys) - top + 1;
  solution = solution.map(
    (id) => (Math.floor(id / oldCols) - top) * cols + (id % oldCols) - left,
  );
  const gateCount = Math.min(
    boss ? 6 : 4,
    boss ? 2 + tier : Math.floor(level / 100),
  );
  const gates = Array.from(
    { length: gateCount },
    (_, i) => solution[Math.floor(((i + 1) * (count - 1)) / (gateCount + 1))],
  );
  return {
    level,
    seed,
    boss,
    cols,
    rows,
    solution,
    gates,
    cells: [...solution].sort((a, b) => a - b),
    start: solution[0],
    end: solution.at(-1),
  };
}
export class OneLine {
  constructor({
    level = 1,
    seed = Math.floor(Math.random() * 4294967296),
    path = [],
  } = {}) {
    this.board = makeLineLevel(level, seed);
    this.path = [];
    this.message = "Mulai dari titik ▶, lalu sambungkan semua titik.";
    for (const id of path) {
      const before = this.path.length;
      if (!this.step(id) || this.path.length !== before + 1)
        throw Error("Invalid saved path");
    }
  }
  get complete() {
    return this.path.length === this.board.cells.length;
  }
  adjacent(a, b) {
    return (
      Math.abs((a % this.board.cols) - (b % this.board.cols)) +
        Math.abs(
          Math.floor(a / this.board.cols) - Math.floor(b / this.board.cols),
        ) ===
      1
    );
  }
  step(id) {
    const b = this.board;
    if (this.complete || !b.cells.includes(id)) return false;
    if (this.path.length > 1 && id === this.path.at(-2)) return this.undo();
    if (!this.path.length && id !== b.start) {
      this.message = "Mulai dari titik bertanda ▶, ya.";
      return false;
    }
    if (
      this.path.includes(id) ||
      (this.path.length && !this.adjacent(this.path.at(-1), id))
    ) {
      this.message =
        "Pilih titik di sebelah ujung garis. Tidak bisa melompat atau mengulang titik.";
      return false;
    }
    const nextGate = b.gates.find((gate) => !this.path.includes(gate));
    if (b.gates.includes(id) && id !== nextGate) {
      this.message = `Lewati gerbang ${b.gates.indexOf(nextGate) + 1} dahulu.`;
      return false;
    }
    if (id === b.end && this.path.length !== b.cells.length - 1) {
      this.message = "Titik ★ adalah akhir. Hubungkan titik lainnya dahulu.";
      return false;
    }
    this.path.push(id);
    this.message = this.complete
      ? "Semua titik terhubung. Hebat!"
      : "Geser atau ketuk titik berikutnya. Bisa mundur lewat garis tadi.";
    return true;
  }
  undo() {
    if (!this.path.length) return false;
    this.path.pop();
    this.message = "Tidak apa-apa, coba arah lain!";
    return true;
  }
  reset() {
    this.path = [];
    this.message = "Mulai lagi dari ▶. Kamu pasti bisa!";
  }
  hint() {
    return this.path.every((id, i) => id === this.board.solution[i])
      ? (this.board.solution[this.path.length] ?? null)
      : null;
  }
}
