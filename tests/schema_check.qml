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
        Qt.quit();
    }
}
