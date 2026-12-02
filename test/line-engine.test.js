import test from "node:test";
import assert from "node:assert/strict";
import { OneLine, makeLineLevel, LINE_LEVELS } from "../app/src/main/assets/src/line-engine.js";
import { LineProgress, LINE_SAVE_KEY } from "../app/src/main/assets/src/line-save.js";
const memory = () => {
  const values = new Map();
  return {
    getItem: (k) => values.get(k) ?? null,
    setItem: (k, v) => values.set(k, v),
    removeItem: (k) => values.delete(k),
  };
};
test("random levels at all tiers and bosses have a complete playable solution", () => {
  for (const level of [
    ...Array.from({ length: 150 }, (_, i) => i + 1),
    199,
    200,
    501,
    999,
    1000,
    4999,
    5000,
    9999,
    LINE_LEVELS,
  ])
    for (const seed of [0, 17, 0xffffffff]) {
      const g = new OneLine({ level, seed }),
        b = g.board;
      assert.equal(new Set(b.solution).size, b.cells.length);
      assert.ok(b.cells.length <= 42 && b.cells.length >= 5);
      assert.equal(b.boss, level % 10 === 0);
      for (const id of b.solution)
        assert.ok(g.step(id), `${level}/${seed}: ${g.message}`);
      assert.equal(g.complete, true);
      assert.equal(g.step(b.start), false);
      if (b.boss) assert.ok(b.gates.length >= 2);
    }
});
test("same seed reproduces a board; seeds vary shapes and solutions", () => {
  const a = makeLineLevel(40, 100);
  assert.deepEqual(a, makeLineLevel(40, 100));
  const designs = new Set(
    Array.from({ length: 20 }, (_, seed) =>
      JSON.stringify(makeLineLevel(40, seed).solution),
    ),
  );
  assert.ok(designs.size > 15);
  assert.ok(
    makeLineLevel(1000, 1).cells.length > makeLineLevel(1, 1).cells.length,
  );
  for (const level of [0, -1, 1.5, 10001, NaN])
    assert.throws(() => makeLineLevel(level, 1));
});
test("moves require adjacent unvisited dots, fixed endpoints and ordered gates", () => {
  const g = new OneLine({ level: 100, seed: 10 }),
    b = g.board;
  assert.equal(g.step(b.end), false);
  assert.ok(g.step(b.start));
  assert.equal(g.step(b.start), false);
  const far = b.cells.find((id) => id !== b.start && !g.adjacent(b.start, id));
  assert.equal(g.step(far), false);
  for (const id of b.solution.slice(1, 5)) assert.ok(g.step(id));
  const length = g.path.length;
  assert.ok(g.step(g.path.at(-2)));
  assert.equal(g.path.length, length - 1);
  assert.ok(g.undo());
  g.reset();
  assert.deepEqual(g.path, []);
  // Try to enter a later gate via a legal adjacent branch, without visiting gate 1.
  const gate = b.gates[1],
    neighbor = b.cells.find((id) => g.adjacent(id, gate));
  g.path = [neighbor];
  assert.equal(g.step(gate), false);
  assert.match(g.message, /gerbang 1/);
  g.path = [b.solution.at(-2)];
  assert.equal(g.step(b.end), false);
  assert.match(g.message, /akhir/);
});
test("hint never changes a player path and save rejects malformed or backtracking paths", () => {
  const g = new OneLine({ level: 10, seed: 22 });
  assert.equal(g.hint(), g.board.start);
  g.step(g.board.start);
  assert.equal(g.hint(), g.board.solution[1]);
  const before = [...g.path];
  g.hint();
  assert.deepEqual(g.path, before);
  assert.throws(
    () => new OneLine({ level: 10, seed: 22, path: [g.board.end] }),
  );
  assert.throws(
    () =>
      new OneLine({
        level: 10,
        seed: 22,
        path: [...g.board.solution.slice(0, 3), g.board.solution[1]],
      }),
  );
});
test("checkpoint restores exact path, seed, level and unlocked progress after closing", () => {
  const storage = memory(),
    progress = new LineProgress(storage),
    g = new OneLine({ level: 10, seed: 234 });
  progress.unlocked = 10;
  g.board.solution.slice(0, 7).forEach((id) => g.step(id));
  assert.ok(progress.save(g));
  const next = new LineProgress(storage),
    restored = next.load();
  assert.deepEqual(restored.board, g.board);
  assert.deepEqual(restored.path, g.path);
  assert.equal(next.unlocked, 10);
  for (const id of restored.board.solution.slice(restored.path.length))
    restored.step(id);
  next.save(restored);
  const completed = new LineProgress(storage);
  assert.equal(completed.load().complete, true);
  assert.equal(completed.unlocked, 11);
  completed.save(new OneLine({ level: 2, seed: 2 }));
  assert.equal(completed.unlocked, 11);
});
test("completed final level stays bounded, corrupt saves fail safely, unavailable storage reports failure", () => {
  const storage = memory(),
    p = new LineProgress(storage),
    g = new OneLine({ level: LINE_LEVELS, seed: 0 });
  g.board.solution.forEach((id) => g.step(id));
  p.save(g);
  assert.equal(p.unlocked, LINE_LEVELS);
  for (const invalid of [
    "{",
    "x".repeat(9000),
    JSON.stringify({ version: 1, unlocked: 1, path: [] }),
    JSON.stringify({ version: 1, level: 10, seed: 0, unlocked: 1, path: [] }),
    JSON.stringify({ version: 1, level: 1, seed: 0, unlocked: 1, path: [999] }),
  ]) {
    storage.setItem(LINE_SAVE_KEY, invalid);
    assert.equal(new LineProgress(storage).load(), null);
    assert.equal(storage.getItem(LINE_SAVE_KEY), null);
  }
  const denied = new LineProgress({
    getItem() {
      throw Error("denied");
    },
    setItem() {
      throw Error("quota");
    },
    removeItem() {},
  });
  assert.equal(denied.load(), null);
  assert.equal(denied.save(g), false);
  assert.equal(denied.available, false);
  assert.equal(new LineProgress().save(g), false);
});
