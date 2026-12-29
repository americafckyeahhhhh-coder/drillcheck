// Run from the repository root after moon build --target js --release.
import { readFileSync, mkdirSync, writeFileSync } from "node:fs";
import { homedir } from "node:os";
import { join } from "node:path";

const read = file => readFileSync(file, "utf8").replaceAll("\r\n", "\n");
const core = join(process.env.MOON_HOME || join(homedir(), ".moon"), "lib", "core");
const moduleVersion = dir => read(join(dir,"moon.mod")).match(/^version\s*=\s*"([^"]+)"/m)[1];
const modules = ["mooncsv","moonknob","moonvar"].map(name => ".mooncakes/moonbitstack/" + name);
const licenses = [
  read("LICENSE"),
  "MoonBit core " + moduleVersion(core) + " · https://github.com/moonbitlang/core",
  read(join(core, "LICENSE")), read(join(core, "NOTICE")),
  "MoonBit Stack · Copyright 2026 Leo Cheng",
  ...modules.map(dir => "https://github.com/" + dir.substring(".mooncakes/".length) + " " + moduleVersion(dir)),
  ...new Set(modules.map(dir => read(join(dir, "LICENSE"))))
].join("\n\n");
const script = read("_build/js/release/build/bridge/bridge.js");
const app = read("web/viewer.js");
if (!script.includes("exports.analyze") || /<\/script/i.test(script + app)) {
  throw new Error("Unexpected JS build. Check the bridge and script boundaries.");
}
const html = read("web/viewer.html")
  .replace("/* CSS */", () => read("web/style.css"))
  .replace("<!-- LICENSES -->", () => licenses.replaceAll("&","&amp;").replaceAll("<","&lt;"))
  .replace("/* MOON */", () => script)
  .replace('/* FIXTURE */ ""', () => JSON.stringify(read("examples/field.csv")).replaceAll("<","\\u003c"))
  .replace("/* APP */", () => app);
mkdirSync("_build/demo", {recursive:true});
writeFileSync("_build/demo/index.html",html);
console.log("Offline viewer: _build/demo/index.html (" + Buffer.byteLength(html) + " bytes)");
