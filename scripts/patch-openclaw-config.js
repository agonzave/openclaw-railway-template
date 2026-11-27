// Idempotent patches to <ROOT>/.openclaw/openclaw.json, applied on every container start.
// - Registers the Claude Code delegation rule with the bootstrap-extra-files hook.
// - Sets agents.defaults.model.primary when OPENCLAW_PRIMARY_MODEL is set.
// The file is created by alphaclaw onboarding, so on first boot it is skipped.
"use strict";

const fs = require("fs");
const path = require("path");

const rootDir = process.env.ALPHACLAW_ROOT_DIR || "/data";
const cfgPath = path.join(rootDir, ".openclaw", "openclaw.json");
const kRuleHookPath = "hooks/claude-code/AGENTS.md";

if (!fs.existsSync(cfgPath)) {
  console.log(
    "[entrypoint] openclaw.json not found (first boot). Complete onboarding, then redeploy once to apply patches.",
  );
  process.exit(0);
}

let cfg;
try {
  cfg = JSON.parse(fs.readFileSync(cfgPath, "utf8"));
} catch (err) {
  throw new Error(`openclaw.json is not valid JSON (${cfgPath}): ${err.message}`);
}

cfg.hooks = cfg.hooks || {};
cfg.hooks.internal = cfg.hooks.internal || {};
cfg.hooks.internal.enabled = true;
cfg.hooks.internal.entries = cfg.hooks.internal.entries || {};
const extra = (cfg.hooks.internal.entries["bootstrap-extra-files"] =
  cfg.hooks.internal.entries["bootstrap-extra-files"] || {});
extra.enabled = true;
extra.paths = Array.isArray(extra.paths) ? extra.paths : [];
if (!extra.paths.includes(kRuleHookPath)) extra.paths.push(kRuleHookPath);

const primary = (process.env.OPENCLAW_PRIMARY_MODEL || "").trim();
if (primary) {
  if (!primary.includes("/")) {
    throw new Error(`OPENCLAW_PRIMARY_MODEL must be "provider/model", got "${primary}"`);
  }
  cfg.agents = cfg.agents || {};
  cfg.agents.defaults = cfg.agents.defaults || {};
  cfg.agents.defaults.model = cfg.agents.defaults.model || {};
  cfg.agents.defaults.model.primary = primary;
  // If the config uses a models allowlist, the primary must be listed or it is blocked.
  // Format not verified against OpenClaw; only applied when the key is already an object.
  const allow = cfg.agents.defaults.models;
  if (allow && typeof allow === "object" && !Array.isArray(allow) && !(primary in allow)) {
    allow[primary] = {};
  }
}

// Atomic write: temp file + rename, keeping a .bak of the previous version.
const tmpPath = `${cfgPath}.tmp`;
fs.copyFileSync(cfgPath, `${cfgPath}.bak`);
fs.writeFileSync(tmpPath, JSON.stringify(cfg, null, 2) + "\n");
fs.renameSync(tmpPath, cfgPath);

console.log(
  `[entrypoint] openclaw.json patched: ${kRuleHookPath} registered` +
    (primary ? `, primary model=${primary}` : ""),
);
