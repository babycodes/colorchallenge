import { OneLine, LINE_LEVELS } from "./line-engine.js";
export const LINE_SAVE_KEY = "papayu-one-line-v1";
export class LineProgress {
  constructor(storage) {
    this.storage = storage;
    this.available = Boolean(storage);
    this.unlocked = 1;
  }
  load() {
    try {
      const raw = this.storage?.getItem(LINE_SAVE_KEY);
      if (!raw) return null;
      if (raw.length > 8192) throw Error("Oversized save");
      const saved = JSON.parse(raw);
      if (
        !saved ||
        saved.version !== 1 ||
        !Number.isInteger(saved.level) ||
        !Number.isInteger(saved.seed) ||
        !Number.isInteger(saved.unlocked) ||
        saved.unlocked < 1 ||
        saved.unlocked > LINE_LEVELS ||
        !Array.isArray(saved.path) ||
        saved.path.length > 42 ||
        saved.level > saved.unlocked
      )
        throw Error("Invalid save");
      const engine = new OneLine(saved);
      this.unlocked = saved.unlocked;
      return engine;
    } catch {
      try {
        this.storage?.removeItem(LINE_SAVE_KEY);
      } catch {}
      return null;
    }
  }
  save(engine) {
    this.unlocked = Math.max(
      this.unlocked,
      Math.min(LINE_LEVELS, engine.board.level + (engine.complete ? 1 : 0)),
    );
    try {
      if (!this.storage) throw Error("Unavailable");
      this.storage.setItem(
        LINE_SAVE_KEY,
        JSON.stringify({
          version: 1,
          unlocked: this.unlocked,
          level: engine.board.level,
          seed: engine.board.seed,
          path: engine.path,
        }),
      );
      this.available = true;
      return true;
    } catch {
      this.available = false;
      return false;
    }
  }
}
