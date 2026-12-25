.pragma library
// Damped springs, solved exactly so they behave the same at 60 and 170 Hz.
// `period` is in ms and means what it does in Windows' own springs: the
// frequency is 1/period, not 2 pi/period. Measured on a 170 fps recording of
// the Windows version, where a swing takes pi * period / sqrt(1 - damping^2).
// `damping` 1 means no overshoot.

function make(value) {
    return { x: value, v: 0, to: value, period: 55, damping: 0.55, wait: 0 };
}

function aim(s, to, period, damping, velocity, wait) {
    s.to = to;
    s.period = Math.max(period, 1);
    s.damping = Math.max(damping, 0.05);
    if (velocity) s.v = velocity;
    s.wait = wait || 0;
}

function snap(s, value) {
    s.x = s.to = value;
    s.v = 0;
    s.wait = 0;
}

// Advances by dt seconds. Returns true while it still moves.
function step(s, dt) {
    if (s.wait > 0) {
        s.wait -= dt * 1000;
        if (s.wait > 0) return true;
        dt = -s.wait / 1000;
        s.wait = 0;
    }
    const w = 1000 / s.period, z = s.damping;
    const d = s.x - s.to;
    if (z < 0.9999) {
        const wd = w * Math.sqrt(1 - z * z), e = Math.exp(-z * w * dt);
        const c = Math.cos(wd * dt), n = Math.sin(wd * dt);
        const b = (s.v + z * w * d) / wd;
        s.x = s.to + e * (d * c + b * n);
        s.v = e * ((-z * w * d + wd * b) * c + (-z * w * b - wd * d) * n);
    } else {
        const r = w * (z - Math.sqrt(Math.max(z * z - 1, 0)));
        const e = Math.exp(-r * dt), b = s.v + r * d;
        s.x = s.to + (d + b * dt) * e;
        s.v = (b - r * (d + b * dt)) * e;
    }
    if (Math.abs(s.x - s.to) < 0.05 && Math.abs(s.v) < 2) {
        s.x = s.to;
        s.v = 0;
        return false;
    }
    return true;
}

// CSS-style cubic bezier easing
function bezier(at, x1, y1, x2, y2) {
    if (at <= 0) return 0;
    if (at >= 1) return 1;
    const curve = (t, a, b) => 3 * (1 - t) * (1 - t) * t * a + 3 * (1 - t) * t * t * b + t * t * t;
    let low = 0, high = 1;
    for (let i = 0; i < 20; i++) {
        const mid = (low + high) / 2;
        if (curve(mid, x1, x2) < at) low = mid; else high = mid;
    }
    return curve(low, y1, y2);
}
