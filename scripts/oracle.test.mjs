// End-to-end cross-check: random mixed-hole CSV -> compiled JSON vs a
// pointwise reference with no endpoint sorting, partition or binary search.
import { test } from "node:test";
import assert from "node:assert/strict";
import { analyze } from "../_build/js/release/build/bridge/bridge.js";

function compare(parts, coverage, rows, start, end) {
  const counts = [0, 0, 0];
  let cursor = start;
  for (const p of parts) {
    assert.equal(p.from_mm, cursor);
    assert.ok(p.to_mm > cursor && p.to_mm <= end);
    for (; cursor < p.to_mm; cursor++) {
      const at = rows.filter(r => r.from <= cursor && cursor < r.to);
      assert.deepEqual(p.layers, at.map(({line, label}) => ({line, label})));
      counts[Math.min(2, at.length)]++;
    }
  }
  assert.equal(cursor, end);
  assert.deepEqual([coverage.gap_mm, coverage.clear_mm, coverage.overlap_mm], counts);
}

test("500 reproducible two-hole sheets with quoting, ties, shuffling and absent layers", () => {
  let seed = 1729;
  function draw(n) {
    seed = (Math.imul(1664525, seed) + 1013904223) >>> 0;
    return Math.floor(n * seed / 4294967296);
  }
  const metres = n => (n / 1000).toFixed(3);
  const quote = s => '"' + s.replaceAll('"', '""') + '"';
  for (let i = 0; i < 500; i++) {
    const raw = [];
    for (const hole of ["A", "孔,二"]) {
      const depth = 1 + draw(75);
      function add(kind, label) {
        const from = draw(depth), to = from + 1 + draw(depth - from);
        raw.splice(draw(raw.length + 1), 0, {hole, depth, kind, label, from, to});
      }
      for (let j = draw(12); j > 0; j--) add("rock", ['灰"岩', "sand", "砂,砾", "🪨"][draw(4)]);
      for (let j = 1 + draw(8); j > 0; j--) add("sample", "S" + j);
    }
    const csv = ["hole,depth_m,kind,label,from_m,to_m"];
    for (const r of raw) {
      r.line = csv.length + 1;
      csv.push([quote(r.hole), metres(r.depth), r.kind, quote(r.label),
        metres(r.from), metres(r.to)].join(","));
    }
    const report = JSON.parse(analyze(csv.join(i % 2 ? "\n" : "\r\n")));
    assert.deepEqual(report.holes.map(h => h.hole), ["A", "孔,二"]);
    for (const h of report.holes) {
      const rows = raw.filter(r => r.hole === h.hole);
      const rocks = rows.filter(r => r.kind === "rock");
      assert.equal(h.depth_mm, rows[0].depth);
      compare(h.spans, h.coverage, rocks, 0, h.depth_mm);
      const targets = rows.filter(r => r.kind === "sample")
        .sort((a,b) => a.from - b.from || a.to - b.to || a.line - b.line);
      assert.equal(h.samples.length, targets.length);
      for (const [j, r] of targets.entries()) {
        const s = h.samples[j];
        assert.deepEqual([s.line,s.label,s.from_mm,s.to_mm], [r.line,r.label,r.from,r.to]);
        compare(s.parts, s.coverage, rocks, r.from, r.to);
      }
    }
  }
});
