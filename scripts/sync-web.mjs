// Pulls the latest built Shadow Fitness web app from GitHub (main branch)
// into ./www and injects the ShadowHealth JS shim.
// Usage: npm run sync-web   (this also runs `npx cap sync ios` afterwards)
// Env overrides: WEB_REPO=owner/name  WEB_REF=branch-or-tag  WEB_DIR=/local/path/to/built/files
import { execFileSync } from "node:child_process";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { fileURLToPath } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
const www = path.join(root, "www");
const repo = process.env.WEB_REPO || "windsorbrooks/shadow-fitness";
const ref = process.env.WEB_REF || "main";
// Files/folders in the web repo that are NOT part of the deployed site.
const SKIP = new Set([".git", ".github", "native", "node_modules", "README.md", "BRIDGE.md", "LICENSE", ".gitignore", ".nojekyll", "CNAME"]);

let src = process.env.WEB_DIR;
let tmp;
if (!src) {
  tmp = fs.mkdtempSync(path.join(os.tmpdir(), "sf-web-"));
  console.log(`> Downloading ${repo}@${ref} ...`);
  execFileSync("git", ["clone", "--depth", "1", "--branch", ref, `https://github.com/${repo}.git`, tmp], { stdio: "inherit" });
  src = tmp;
}
if (!fs.existsSync(path.join(src, "index.html"))) {
  console.error(`x No index.html found in ${src}`);
  process.exit(1);
}

fs.rmSync(www, { recursive: true, force: true });
fs.mkdirSync(www, { recursive: true });
for (const name of fs.readdirSync(src)) {
  if (SKIP.has(name) || name.endsWith(".md")) continue;
  fs.cpSync(path.join(src, name), path.join(www, name), { recursive: true });
}

// Inject the ShadowHealth shim before the app bundle so window.Capacitor.Plugins.ShadowHealth exists
// even though the web build does not bundle @capacitor/core.
fs.copyFileSync(path.join(root, "web-shim", "shadow-health.js"), path.join(www, "shadow-health.js"));
const idx = path.join(www, "index.html");
let html = fs.readFileSync(idx, "utf8");
if (!html.includes("shadow-health.js")) {
  html = html.replace(/<head>/i, '<head>\n<script src="shadow-health.js"></script>');
  fs.writeFileSync(idx, html);
}
let sha = "";
try { sha = execFileSync("git", ["-C", src, "rev-parse", "--short", "HEAD"]).toString().trim(); } catch {}
fs.writeFileSync(path.join(www, "web-version.txt"), `${repo}@${ref} ${sha} synced ${new Date().toISOString()}\n`);
if (tmp) fs.rmSync(tmp, { recursive: true, force: true });
console.log(`> www/ updated from ${repo}@${ref} ${sha}`);
