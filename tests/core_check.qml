import QtQuick
import "../core"
import "../core/spring.js" as Spring
Window {
    width: 900; height: 110; visible: true; color: "#7a7a88"
    Goo { id: g; anchors.fill: parent; sheen: 0.4; borderWidth: 1
        shapes: [Qt.vector4d(60,55,24,24), Qt.vector4d(230,55,125,24), Qt.vector4d(373,55,10,20), Qt.vector4d(640,55,120,24)]
        blob: Qt.vector4d(420,55,40,15) }
    function check(name, ok) { console.log(ok ? "ok  " : "FAIL", name); }
    Component.onCompleted: {
        // The same motion must result from one long or many short steps.
        for (const z of [0.55, 1]) {
            const a = Spring.make(0), b = Spring.make(0);
            Spring.aim(a, 100, 55, z); Spring.aim(b, 100, 55, z);
            Spring.step(a, 0.02); for (let i = 0; i < 20; i++) Spring.step(b, 0.001);
            check("frame rate independent, damping " + z, Math.abs(a.x-b.x) < 0.01 && Math.abs(a.v-b.v) < 1);
        }
        const o = Spring.make(0); Spring.aim(o, 100, 55, 0.55); let peak = 0, n = 0;
        while (Spring.step(o, 1/170) && n++ < 1000) peak = Math.max(peak, o.x);
        check("overshoots then settles, peak " + peak.toFixed(1), peak > 105 && o.x === 100);
        const d = Spring.make(0); Spring.aim(d, 100, 55, 1, 0, 50); Spring.step(d, 0.03);
        check("delay holds", d.x === 0);
        // Windows, from a 170 fps recording: at 50 ms and damping 0.4125 the
        // blob swings back about 165 ms after its first overshoot.
        const s = Spring.make(1990), turns = []; Spring.aim(s, 1795, 50, 0.4125);
        for (let t = 0, was = -1; t < 0.6; t += 0.001) { Spring.step(s, 0.001); if (was * s.v < 0) turns.push(t * 1000); if (s.v) was = s.v; }
        check("swings like Windows, " + (turns[1] - turns[0]).toFixed(0) + " ms", Math.abs(turns[1] - turns[0] - 165) < 15);
        Qt.quit();
    }
}
