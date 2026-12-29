import { test } from "node:test";
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { readFileSync } from "node:fs";

function cli(path, expected, input) {
  const result = spawnSync(process.execPath, ["scripts/check.mjs", path], {
    encoding: "utf8", input
  });
  assert.equal(result.status, expected, result.stderr);
  assert.equal(result.stderr, "");
  return JSON.parse(result.stdout);
}

test("two holes, one gap, one overlap and no cross-hole ambiguity", () => {
  const report = cli("examples/field.csv", 1);
  assert.equal(report.status, "review");
  const [a, b] = report.holes;
  assert.deepEqual(a.coverage, { clear_mm: 9300, gap_mm: 200, overlap_mm: 500 });
  const s = a.samples[1];
  assert.deepEqual(s.coverage, { clear_mm: 2300, gap_mm: 200, overlap_mm: 500 });
  assert.deepEqual(s.parts.map(p => p.layers.map(l => l.line)), [[3], [3, 4], [4], [], [5]]);
  assert.equal(b.samples[0].parts[0].layers[0].line, 8);
  assert.equal(b.samples[0].coverage.clear_mm, 1250);
  assert.deepEqual(cli("-", 1, readFileSync("examples/field.csv")), report);
});

test("quoted Chinese sample crosses an exact boundary by 1 mm on each side", () => {
  const r = cli("examples/clean.csv", 0);
  assert.equal(r.status, "ok");
  const s = r.holes[0].samples[0];
  assert.equal(s.label, "样,01");
  assert.deepEqual(s.parts.map(p => p.to_mm - p.from_mm), [1, 1]);
});

test("invalid input never yields partial data", () => {
  const r = cli("examples/invalid.csv", 2);
  assert.equal(r.status, "invalid");
  assert.deepEqual(r.holes, []);
  assert.deepEqual(r.errors.map(e => [e.code, e.line, e.other_line]),
    [["duplicate_sample", 4, 3], ["past_end", 5, undefined]]);
  assert.equal(cli("-", 2, Buffer.from([0xff])).errors[0].code, "invalid_utf8");
  assert.equal(cli("-", 2, Buffer.alloc(4000001)).errors[0].code, "csv_limit");
  assert.equal(cli("examples/missing.csv", 2).errors[0].code, "read_failed");
});
