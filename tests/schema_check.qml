import QtQuick
import "../core/schema.js" as Schema
QtObject {
    function check(n, ok) { console.log(ok ? "ok  " : "FAIL", n); }
    Component.onCompleted: {
        const keys = Schema.S.map(s => s.key);
        check(keys.length + " settings, all keys unique", new Set(keys).size === keys.length);
        check("defaults are valid", Schema.S.every(s => Schema.check(s.key, s.def) === s.def));
        check("defaults save as nothing", Object.keys(Schema.clean(Schema.defaults())).length === 0);
        for (const set of [Schema.themes, Schema.motionPresets])
            for (const n in set) check("preset " + n, Object.keys(Schema.clean(set[n])).length === Object.keys(set[n]).length);
        check("clamps numbers", Schema.check("bounce", 500) === 90);
        check("drops junk", Object.keys(Schema.clean({ bounce: "x", nope: 1, accent: "red", edge: "middle" })).length === 0);
        check("sections exist", Schema.S.every(s => Schema.sections.some(x => x[0] === s.section)));
        const shown = Schema.categories.reduce((all, c) => all.concat(c[2]), []), names = Schema.sections.map(s => s[0]);
        check("every page is in one category", shown.length === names.length && names.every(n => shown.includes(n)));
        const d = Schema.defaults();
        for (const p of names) {
            const n = Schema.groups(p).reduce((sum, g) => sum + Schema.rows(p, g, d, false).length, 0);
            if (n > 10) check(p + " opens with " + n + " rows", false);
        }
        const open = names.reduce((all, p) => Schema.groups(p).reduce((some, g) => some.concat(Schema.rows(p, g, d, true)), all), []), asleep = Schema.S.filter(s => !s.drawn && !Schema.works(s, d));
        check("More shows every setting that does something", Schema.S.every(s => s.drawn || open.includes(s) || asleep.includes(s)));
        check("search finds every setting by its name and its key", Schema.S.every(s => Schema.find(s.label.toLowerCase()).includes(s) && Schema.find(s.key.toLowerCase()).includes(s)));
        check("a changed setting is always shown", Schema.S.every(s => s.drawn || Schema.rows(s.section, s.group, Object.assign({}, d, { [s.key]: typeof s.def === "string" ? "x" : null }), false).includes(s)));
        check("what a setting needs can be met", Schema.S.every(s => Schema.works(s, d) || [["accentSource", "wallpaper"], ["pillGradient", true], ["pillOpacity", 0.5], ["borderWidth", 1], ["glow", 5], ["hide", "auto-hide"],
            ["appTitles", true], ["mediaSpin", true], ["eqOn", true], ["micFx", "robot"], ["micFx", "your own"], ["shareOn", true], ["weatherPlace", "x"], ["switcherStyle", "icons"], ["snap", true]].some(c => Schema.works(s, Object.assign({}, d, { [c[0]]: c[1] })))));
        Qt.quit();
    }
}
