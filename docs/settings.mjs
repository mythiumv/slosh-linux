// Writes the settings reference from core/schema.js, so it can never be out of date.
import { readFileSync, writeFileSync } from "node:fs";
const source = readFileSync(new URL("../core/schema.js", import.meta.url), "utf8").replace(".pragma library", "");
const { S, sections, categories, themes, motionPresets, modules, extra } = new Function(source + "\nreturn { S, sections, categories, themes, motionPresets, modules, extra };")();

const cell = t => String(t).replace(/\|/g, "\\|").replace(/</g, "&lt;").replace(/\*/g, "\\*");
const code = t => "`" + String(t).replace(/\|/g, "\\|") + "`";
const unit = s => s.unit ? (s.unit === "%" ? "%" : " " + s.unit) : "";
function values(s) {
    switch (s.type) {
    case "bool": return "`true`, `false`";
    case "choice": return s.options.map(o => code(JSON.stringify(o))).join(", ");
    case "color": return "`\"#rrggbb\"` or `\"#aarrggbb\"`";
    case "int": case "real": return `${s.min} to ${s.max}${unit(s)}`;
    default: return "Text";
    }
}
// Told as a sentence, as in the settings window
function about(s) {
    const first = s.needs?.first;
    return [s.hint, first].filter(Boolean).map(t => cell(t).replace(/\.?$/, ".")).join(" ");
}
const out = [`---
title: Settings reference
description: Every setting of Slosh, with its key, its default and what it accepts.
tableOfContents: { maxHeadingLevel: 3 }
editUrl: false
---

<!-- Written by docs/settings.mjs from core/schema.js. Do not edit. -->

All ${S.length} settings, in the order of the settings window. The key is the name in \`~/.config/slosh/config.json\`, and the one the [commands](../commands/) use:

\`\`\`bash
qs -c slosh ipc call slosh get bounce
qs -c slosh ipc call slosh set bounce 60
\`\`\`

Numbers outside their range are moved to its nearest end. Other values that do not fit are ignored.
`];
for (const [category, , pages] of categories) {
    const rows = pages.map(p => [p, S.filter(s => s.section === p)]).filter(([, r]) => r.length);
    if (!rows.length) continue;
    out.push(`## ${category}\n`);
    for (const [page, all] of rows) {
        const name = sections.find(s => s[0] === page)[1];
        out.push(`### ${name}\n`);
        for (const group of new Set(all.map(s => s.group))) {
            out.push(`#### ${group}\n`, "| Setting | Key | Default | Accepts |", "|---|---|---|---|");
            for (const s of all.filter(s => s.group === group))
                out.push(`| **${cell(s.label)}**${about(s) ? "<br>" + about(s) : ""} | ${code(s.key)} | ${code(JSON.stringify(s.def))} | ${values(s)} |`);
            out.push("");
        }
    }
}
const list = all => Object.entries(all).map(([n, v]) => `| ${n} | ${Object.entries(v).map(([k, x]) => code(k + ": " + JSON.stringify(x))).join(", ") || "The defaults"} |`).join("\n");
out.push(`## Themes and motion presets

A theme or a preset sets several settings at once. Undo takes it back in one step.

| Theme | Sets |
|---|---|
${list(themes)}

| Motion | Sets |
|---|---|
${list(motionPresets)}

## Settings with an editor of their own

These three have no single value to type. Slosh writes them for you.

| Key | Holds | Edited under |
|---|---|---|
| \`layout\` | The pills at the start, center and end of the bar, and the modules in each | Bar › Layout |
| \`actions\` | What a click or scroll does, where you changed it | Control › Actions |
| \`custom\` | Your own command modules | Bar › Custom modules |

The names a layout can use: ${modules.map(m => code(m[0])).join(", ")}, and \`custom:\` followed by the name of a module of yours. This is the layout Slosh starts with:

\`\`\`json
${JSON.stringify(extra.layout)}
\`\`\`
`);
writeFileSync(new URL("src/content/docs/settings.md", import.meta.url), out.join("\n"));
console.log(`${S.length} settings written`);
