.pragma library
// Wallpaper sites, their filters, and colors taken from a picture. Nothing here talks to anything.

const sites = {
    wallhaven: { hint: "Search Wallhaven, or leave it empty", filters: ["kind", "sort", "size", "shape", "color"], note: "" },
    openverse: { hint: "Search free photos, such as mountains", filters: ["shape"], note: "Freely licensed pictures from Flickr, Wikimedia and others" },
    nasa: { hint: "Search NASA, such as nebula", filters: ["size", "shape"], note: "Pictures by NASA" },
    bing: { hint: "Search the last two weeks", filters: [], note: "Bing's daily pictures" }
};
const filters = {
    kind: ["all", "general", "anime", "people"],
    sort: ["popular", "newest", "relevant", "most viewed", "random"],
    size: ["any size", "1080p", "1440p", "4k"],
    shape: ["any shape", "wide", "ultrawide", "portrait"]
};
const start = { kind: "all", sort: "popular", size: "1080p", shape: "wide", color: "" };
const least = { "1080p": [1920, 1080], "1440p": [2560, 1440], "4k": [3840, 2160] };
// Some of the colors Wallhaven can search by
const colors = ["990000", "ff6600", "ffff00", "77cc33", "336600", "66cccc", "0066cc", "333399", "993399", "ea4c88", "663300", "ffffff", "999999", "000000"];

const home = { wallhaven: "https://wallhaven.cc/api/v1/search", openverse: "https://api.openverse.org/v1/images/", nasa: "https://images-api.nasa.gov/search", bing: "https://www.bing.com/HPImageArchive.aspx" };
function query(values) { return Object.keys(values).filter(k => values[k] !== "").map(k => k + "=" + encodeURIComponent(values[k])).join("&"); }
// The address of a page of results. Only pictures that are safe for work.
function address(site, words, f, page, base) {
    words = words.trim();
    const q = {
        wallhaven: () => ({ q: words, categories: { general: "100", anime: "010", people: "001" }[f.kind] ?? "111", purity: "100",
            sorting: { popular: "toplist", newest: "date_added", relevant: "relevance", "most viewed": "views", random: "random" }[f.sort],
            topRange: f.sort === "popular" ? (words ? "1y" : "1M") : "", atleast: least[f.size]?.join("x") ?? "",
            ratios: { wide: "16x9,16x10", ultrawide: "21x9,32x9", portrait: "portrait" }[f.shape] ?? "", colors: f.color, page: page }),
        openverse: () => ({ q: words || "landscape", page: page, page_size: 20, size: "large", mature: "false", aspect_ratio: { wide: "wide", ultrawide: "wide", portrait: "tall" }[f.shape] ?? "" }),
        nasa: () => ({ q: words || "nebula", media_type: "image", page: page, page_size: 60 }),
        bing: () => ({ format: "js", idx: page > 1 ? 7 : 0, n: 8, mkt: "en-US" })
    }[site]();
    return (base ? base + "/" + site : home[site]) + "?" + query(q);
}
function web(u) { return typeof u === "string" && /^https?:\/\//.test(u) ? u : ""; }
function fits(p, f, by) {
    const need = by.includes("size") && least[f.size], r = p.w / p.h;
    if (need && !(p.w >= need[0] && p.h >= need[1])) return false;
    if (!by.includes("shape") || !p.w) return true;
    return f.shape === "wide" ? r >= 1.3 : f.shape === "ultrawide" ? r >= 2 : f.shape === "portrait" ? r < 1 : true;
}
// { list, more }, or null when it is not an answer. A picture is { id, name, thumb, full, w, h }.
function read(site, text, words, f, page) {
    let d;
    try { d = JSON.parse(text); } catch (e) { return null; }
    let list, more;
    if (site === "wallhaven") {
        if (!Array.isArray(d?.data)) return null;
        list = d.data.map(p => ({ id: p.id, name: p.resolution, thumb: p.thumbs?.large, full: p.path, w: p.dimension_x, h: p.dimension_y }));
        more = page < (d.meta?.last_page ?? 1);
    } else if (site === "openverse") {
        if (!Array.isArray(d?.results)) return null;
        list = d.results.map(p => ({ id: p.id, name: [p.title, p.creator && "by " + p.creator, p.license && "CC " + p.license].filter(t => t).join(" · "), thumb: p.thumbnail, full: p.url, w: p.width, h: p.height }));
        more = page < Math.min(d.page_count ?? 1, 12);      // It goes no further without an account
    } else if (site === "nasa") {
        if (!Array.isArray(d?.collection?.items)) return null;
        list = d.collection.items.map(p => {
            const all = (p.links ?? []).filter(l => /\.(jpe?g|png)$/i.test(l.href ?? "") && l.width > 0), big = all.reduce((a, b) => b.width > (a?.width ?? 0) ? b : a, null);
            const small = all.filter(l => l.width >= 400).reduce((a, b) => b.width < (a?.width ?? 1e9) ? b : a, null);
            return { id: p.data?.[0]?.nasa_id, name: p.data?.[0]?.title, thumb: (small ?? big)?.href, full: big?.href, w: big?.width, h: big?.height };
        });
        more = d.collection.items.length >= 60;
    } else {
        if (!Array.isArray(d?.images)) return null;
        const want = words.trim().toLowerCase();
        list = d.images.filter(p => (p.title + " " + p.copyright).toLowerCase().includes(want))
            .map(p => ({ id: String(p.urlbase).replace(/^.*id=OHR\./, ""), name: p.copyright, thumb: "https://www.bing.com" + p.urlbase + "_800x480.jpg", full: "https://www.bing.com" + p.urlbase + "_UHD.jpg", w: 3840, h: 2160 }));
        more = page < 2;
    }
    const by = sites[site].filters;
    return { more: more, list: list.map(p => Object.assign(p, { id: String(p.id ?? ""), name: String(p.name ?? ""), thumb: web(p.thumb), full: web(p.full) })).filter(p => p.id && p.thumb && p.full && fits(p, f, by)) };
}
// What a picture is called in the folder
function fileName(site, picture) {
    const end = /\.(jpe?g|png|webp)(?:$|\?)/i.exec(picture.full);
    return (site + "-" + picture.id).replace(/[^\w-]/g, "_").slice(0, 100) + "." + (end ? end[1].toLowerCase() : "jpg");
}

// Colors are { h, s, l }, each 0 to 1
function hex(c) {
    const a = c.s * Math.min(c.l, 1 - c.l), part = n => { const k = (n + c.h * 12) % 12; return Math.round((c.l - a * Math.max(-1, Math.min(k - 3, 9 - k, 1))) * 255); };
    return [part(0), part(8), part(4)];
}
function code(c) { return "#" + hex(c).map(x => x.toString(16).padStart(2, "0")).join(""); }
// A few accents from a picture's colors, the most vivid first, each clearly unlike the others
function accents(all, dark, most) {
    const out = [], near = (a, b) => Math.min(Math.abs(a - b), 1 - Math.abs(a - b));
    for (const c of all.filter(c => c.s > 0.12 && c.l > 0.08 && c.l < 0.95).sort((a, b) => b.s * (1 - Math.abs(b.l - 0.55)) - a.s * (1 - Math.abs(a.l - 0.55)))) {
        if (out.length >= most) break;
        if (out.every(o => near(o.h, c.h) > 0.055)) out.push({ h: c.h, s: Math.min(Math.max(c.s, 0.35), 0.95), l: dark ? Math.max(c.l, 0.62) : Math.min(c.l, 0.4) });
    }
    return out.map(code);
}

const plain = '{\n  "$schema": "https://github.com/fastfetch-cli/fastfetch/raw/master/doc/json_schema.json",\n  "display": { "color": { "keys": "38;2;189;189;189", "title": "38;2;230;230;230" } }\n}\n';
// fastfetch's settings in the color of a picture. Its grays keep how light they are and take on the color;
// without any, the named color of the keys is replaced.
function tint(text, color) {
    if (!color) return text;
    let any = false;
    const out = text.replace(/([34]8;2;)(\d+);(\d+);(\d+)/g, (all, start, r, g, b) => {
        if (Math.max(r, g, b) - Math.min(r, g, b) > 12) return all;
        any = true;
        const l = (+r + +g + +b) / 765;
        return start + hex({ h: color.h, s: Math.min(color.s, 0.75) * (l > 0.8 ? 0.6 : 1), l: l }).join(";");
    });
    return any ? out : text.replace(/("(?:keys|title)"\s*:\s*)"[a-z_]+"/g, (all, start) => start + '"38;2;' + hex(color).join(";") + '"');
}
// Takes the color out again, also after you changed something else in the file
function untint(now, before, written) {
    if (now === written) return before;
    const all = t => t.match(/[34]8;2;\d+;\d+;\d+/g) ?? [], was = all(before ?? plain), is = all(written), back = {};
    is.forEach((c, i) => back[c] = was[i] ?? c);
    return now.replace(/[34]8;2;\d+;\d+;\d+/g, c => back[c] ?? c);
}
