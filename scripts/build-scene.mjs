// Bundles the shared scene into the Mac app's web resources (mac/Scene).
// The output is committed so the Swift build never needs Node.
import { build } from "esbuild";
import { copyFile, mkdir, writeFile } from "node:fs/promises";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const root = join(dirname(fileURLToPath(import.meta.url)), "..");
const out = join(root, "mac", "Scene");
await mkdir(join(out, "fonts"), { recursive: true });

await build({
  entryPoints: [join(root, "scene", "mac.ts")],
  bundle: true,
  minify: true,
  format: "iife",
  target: ["safari16"],
  outfile: join(out, "scene.js"),
  legalComments: "none",
});

await copyFile(join(root, "scene", "scene.css"), join(out, "scene.css"));

const fonts = [
  ["@fontsource-variable/bricolage-grotesque", "bricolage-grotesque-latin-standard-normal.woff2", "Bricolage Grotesque Variable", "200 800", "font-stretch: 75% 100%;"],
  ["@fontsource-variable/figtree", "figtree-latin-wght-normal.woff2", "Figtree Variable", "300 900", ""],
];
let css = "";
for (const [pkg, file, family, weight, extra] of fonts) {
  await copyFile(join(root, "node_modules", pkg, "files", file), join(out, "fonts", file));
  css += `@font-face{font-family:"${family}";font-style:normal;font-display:block;font-weight:${weight};${extra}src:url(fonts/${file}) format("woff2-variations")}\n`;
}
await writeFile(join(out, "fonts.css"), css);

await writeFile(
  join(out, "host.css"),
  `html,body{margin:0;background:transparent;overflow:hidden;color-scheme:light}
#stage{display:inline-block;width:max-content;padding:16px 26px 44px}
`,
);

await writeFile(
  join(out, "index.html"),
  `<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width">
<title>deskmates</title>
<link rel="stylesheet" href="fonts.css">
<link rel="stylesheet" href="scene.css">
<link rel="stylesheet" href="host.css">
</head>
<body>
<div id="stage"></div>
<script src="scene.js"></script>
</body>
</html>
`,
);
console.log("scene built ->", out);
