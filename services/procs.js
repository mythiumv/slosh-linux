.pragma library
// Sorts processes into what a person would call an app, a background process or
// a part of the system. No Qt in here, so tests can feed it anything.

function plain(unit) { return unit.replace(/\\x([0-9a-f]{2})/g, (_, h) => String.fromCharCode(parseInt(h, 16))); }
function unitOf(group) { return plain((group || "").split("/").pop()); }
// app-org.kde.dolphin-1234.scope, app-firefox@autostart.service: what may be the desktop file, best guess first
function idsOf(unit) {
    const m = /^app-(.+)\.(scope|service)$/.exec(unit);
    if (!m) return [];
    const base = m[1].includes("@") ? m[1].split("@")[0] : m[1].replace(/-[^-]*$/, "");
    const out = [base];
    if (base.includes("-")) out.push(base.slice(base.indexOf("-") + 1));     // app-<launcher>-<id>-<number>
    return out;
}
function isSystem(p) {
    if (p.kernel || p.safe === 2) return true;
    const g = p.group || "";
    return /\/(session|background)\.slice(\/|$)/.test(g) || /\/(init\.scope|session-[^/]*\.scope)$/.test(g) || g.startsWith("/system.slice") || (p.safe === 1 && !/\/app-/.test(g));
}

// info: { pid: what stays the same }, windows: [{ pid, id, name }]
// Returns { pid: key of the entry it belongs to } and the entries without numbers
function sort(info, windows, find) {
    const byPid = {}, entries = {}, home = {}, first = {};
    for (const w of windows) if (info[w.pid] && !byPid[w.pid]) byPid[w.pid] = w;
    const entry = (key, make) => entries[key] || (entries[key] = Object.assign({ key: key, roots: [], members: [] }, make()));
    const windowKey = w => w.id ? "a:" + w.id : "w:" + w.pid;
    // The first window of each unit takes in helpers that let go of their parent
    for (const pid in byPid) {
        const unit = unitOf(info[pid].group), was = first[unit];
        if (/^app-/.test(unit) && (!was || info[pid].born < info[was].born)) first[unit] = pid;
    }
    for (const pid in info) {
        const p = info[pid], unit = unitOf(p.group);
        if (p.kernel) { entry("kernel", () => ({ kind: "system", name: "Linux kernel", icon: "" })).members.push(p.pid); home[pid] = "kernel"; continue; }
        // The nearest one above it with a window, as long as it is in the same unit
        let up = p, w = null;
        for (let n = 0; up && n < 64; n++) {
            if (up.group !== p.group) break;
            if (byPid[up.pid]) { w = byPid[up.pid]; break; }
            up = info[up.parent];
        }
        if (!w && first[unit]) w = byPid[first[unit]];
        let key;
        if (w) {
            key = windowKey(w);
            entry(key, () => { const e = find([w.id]) || find(idsOf(unit)); return { kind: "apps", name: e?.name || w.name || p.name, icon: e?.icon || "" }; });
            if (byPid[pid]) entries[key].roots.push(p.pid);
        } else if (/^app-/.test(unit) || /\.service$/.test(unit) && !/^user@/.test(unit)) {
            const e = find(idsOf(unit));    // An app that runs twice is one entry
            key = "u:" + (e?.id || unit);
            entry(key, () => { return { kind: isSystem(p) ? "system" : "background", name: e?.name || "", icon: e?.icon || "", unit: unit }; });
        } else {
            // Helpers with the same name go under the one that started them
            up = p;
            for (let n = 0; n < 64; n++) { const q = info[up.parent]; if (!q || q.name !== p.name || q.group !== p.group) break; up = q; }
            key = "p:" + up.pid + "@" + up.born;
            entry(key, () => ({ kind: isSystem(p) ? "system" : "background", name: up.name, icon: "" }));
        }
        entries[key].members.push(p.pid);
        home[pid] = key;
    }
    for (const key in entries) {
        const e = entries[key], old = e.members.slice().sort((a, b) => info[a].born - info[b].born || a - b);
        e.members = old;
        if (!e.name) e.name = old.length === 1 ? info[old[0]].name : idsOf(e.unit)[0] || e.unit.replace(/(@.*)?\.service$/, "");
        // Ending starts from the first one that may be ended
        if (!e.roots.length) {
            const seen = {};
            for (const p of old) if (info[p].safe === 0 && !seen[info[p].group]) { seen[info[p].group] = true; e.roots.push(p); }
            if (key.startsWith("p:")) e.roots = e.roots.slice(0, 1);
        }
        e.roots = e.roots.filter(p => info[p].safe === 0);
        e.safe = e.roots.length ? 0 : old.some(p => info[p].safe === 1) ? 1 : 2;
        e.pid = e.roots[0] ?? old[0];
        e.user = info[e.pid].user;
    }
    return { home: home, entries: entries };
}

// Adds one round of numbers: [pid, cpu, memory, disk, gpu, threads] each
function fill(sorted, info, list, share) {
    const table = {}, of = {};
    for (const n of list) {
        const p = info[n[0]], key = sorted.home[n[0]];
        if (!p || !key) continue;
        const row = { key: "c:" + p.pid + "@" + p.born, parent: key, kind: sorted.entries[key].kind, name: p.name, icon: "", pid: p.pid, user: p.user, safe: p.safe, exe: p.exe, cmd: p.cmd, token: p.pid + "@" + p.born,
            cpu: n[1] / share, memory: n[2], disk: n[3], gpu: n[4], threads: n[5], count: 1, members: [] };
        table[row.key] = row;
        (of[key] || (of[key] = [])).push(row);
    }
    for (const key in of) {
        const e = sorted.entries[key], sum = name => of[key].reduce((s, r) => r[name] === null ? s : (s ?? 0) + r[name], null), main = info[e.pid];
        table[key] = { key: key, kind: e.kind, name: e.name, icon: e.icon, pid: e.pid, user: e.user, safe: e.safe, exe: main?.exe ?? "", cmd: main?.cmd ?? "", token: e.pid + "@" + (main?.born ?? 0), tokens: e.roots.map(r => r + "@" + info[r].born), count: of[key].length, members: of[key].map(r => r.key),
            cpu: sum("cpu") ?? 0, memory: sum("memory") ?? 0, disk: sum("disk"), gpu: sum("gpu"), threads: sum("threads") ?? 0 };
    }
    return table;
}

const kinds = [["apps", "Apps"], ["background", "Background processes"], ["system", "System processes"]];
function matches(r, q) { return r.name.toLowerCase().includes(q) || String(r.pid) === q || (r.cmd || "").toLowerCase().includes(q); }
// The keys to show, from top to bottom. A heading is "h:" and its kind.
function order(table, o) {
    const q = o.search.trim().toLowerCase(), by = o.sort, way = o.up ? 1 : -1;
    const compare = (a, b) => {
        const x = a[by], y = b[by];
        const d = typeof x === "string" || typeof y === "string" ? String(x).localeCompare(String(y)) : (x ?? -1) - (y ?? -1);
        return d * way || a.name.localeCompare(b.name) || a.pid - b.pid;
    };
    const rows = Object.values(table), shown = {}, out = [], counts = { apps: 0, background: 0, system: 0 };
    const top = rows.filter(r => o.tree ? !r.parent : r.parent).filter(r => {
        if (!q || matches(r, q)) return true;
        shown[r.key] = r.members.filter(m => matches(table[m], q));
        return shown[r.key].length > 0;
    }).sort(compare);
    const put = r => {
        out.push(r.key);
        if (r.count < 2) return;
        if (shown[r.key]) out.push(...shown[r.key].map(k => table[k]).sort(compare).map(m => m.key));
        else if (o.unfolded[r.key]) out.push(...r.members.map(k => table[k]).sort(compare).map(m => m.key));
    };
    if (!o.groups) top.forEach(put);
    else for (const [kind] of kinds) {
        const mine = top.filter(r => r.kind === kind);
        if (!mine.length) continue;
        counts[kind] = mine.length;
        out.push("h:" + kind);
        if (!o.folded[kind] || q) mine.forEach(put);
    }
    return { keys: out, counts: counts };
}
