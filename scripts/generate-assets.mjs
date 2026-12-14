// Writes the project's original illustrations into public/assets/.
//   node scripts/generate-assets.mjs
// All art is generated here (no third-party images). Every image can be
// replaced from ADMIN > Website content (uploads are stored in the media volume).
import { mkdirSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import { scenes } from "./assets/scenes.mjs";
import { icons } from "./assets/icons.mjs";

const out = join(dirname(fileURLToPath(import.meta.url)), "..", "public", "assets");
let n = 0;
for (const [file, make] of Object.entries({ ...scenes, ...icons })) {
  const target = join(out, file);
  mkdirSync(dirname(target), { recursive: true });
  writeFileSync(target, make());
  n++;
}
console.log(`generated ${n} assets in public/assets`);
