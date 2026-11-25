// Copy the twgame R sources into public/r so webR can fetch and source them.
// r/twgame/R is the single source of truth; public/r is generated (gitignored).
import { copyFileSync, mkdirSync, readdirSync, rmSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const here = dirname(fileURLToPath(import.meta.url));
const src = join(here, "..", "..", "r", "twgame", "R");
const dest = join(here, "..", "public", "r");

rmSync(dest, { recursive: true, force: true });
mkdirSync(dest, { recursive: true });
const files = readdirSync(src).filter((f) => f.endsWith(".R")).sort();
for (const f of files) copyFileSync(join(src, f), join(dest, f));
writeFileSync(join(dest, "manifest.json"), JSON.stringify(files));
console.log(`Copied ${files.length} R files to public/r`);
