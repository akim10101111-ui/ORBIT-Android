import fs from "node:fs";
const css = fs.readFileSync("patches/mobile-polish.css", "utf8");
const target = "opex/src/mobile-polish.css";
fs.writeFileSync(target, css);
const entry = "opex/src/index.js";
let source = fs.readFileSync(entry, "utf8");
if (!source.includes('./mobile-polish.css')) {
  source = source.replace('import "./index.css";', 'import "./index.css";\nimport "./mobile-polish.css";');
  fs.writeFileSync(entry, source);
}
