#!/usr/bin/env node
// File and process boundary only. All interpretation is done by MoonBit.
import { createReadStream } from "node:fs";
import { analyze } from "../_build/js/release/build/bridge/bridge.js";

const args = process.argv.slice(2);
const usage = "Usage: node scripts/check.mjs FILE.csv | -  (UTF-8, 4000000 bytes max)";

function invalid(code) {
  process.stdout.write(JSON.stringify({
    status: "invalid", holes: [], errors: [{ code, line: 0, field: "table" }]
  }) + "\n");
  process.exitCode = 2;
}

async function check(filename) {
  const chunks = [];
  let size = 0;
  try {
    for await (const chunk of filename === "-" ? process.stdin : createReadStream(filename)) {
      size += chunk.length;
      if (size > 4_000_000) return invalid("csv_limit");
      chunks.push(chunk);
    }
  } catch {
    return invalid("read_failed");
  }
  let input;
  try {
    input = new TextDecoder("utf-8", { fatal: true, ignoreBOM: true }).decode(Buffer.concat(chunks));
  } catch {
    return invalid("invalid_utf8");
  }
  const result = analyze(input);
  const { status } = JSON.parse(result);
  process.exitCode = { ok: 0, review: 1, invalid: 2 }[status];
  process.stdout.write(result + "\n");
}

if (args.length !== 1 || args[0] === "--help") {
  console.error(usage);
  process.exitCode = args.length === 1 ? 0 : 2;
} else {
  await check(args[0]);
}
