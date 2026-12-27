// Every link and picture of the built site has to lead somewhere, headings included.
import { existsSync, readFileSync, readdirSync } from "node:fs";
const dist = new URL("dist", import.meta.url).pathname, base = "/slosh-linux/", site = "https://site";
const pages = readdirSync(dist, { recursive: true }).filter(f => f.endsWith(".html"));
const read = f => readFileSync(`${dist}/${f}`, "utf8");
const bad = [];
let count = 0;
for (const page of pages) {
    const here = site + base + page.replace(/index\.html$/, "");
    for (const [, link] of read(page).matchAll(/\s(?:href|src)="([^"]+)"/g)) {
        const to = new URL(link.replace(/&amp;/g, "&"), here);
        if (to.origin !== site) continue;       // Other websites, and data:
        count++;
        const path = decodeURIComponent(to.pathname);
        let file = path.startsWith(base) ? path.slice(base.length) : null;
        if (file !== null && (file === "" || file.endsWith("/"))) file += "index.html";
        if (file === null || !existsSync(`${dist}/${file}`)) bad.push(`${page}: ${link}`);
        else if (to.hash && file.endsWith(".html") && !read(file).includes(`id="${decodeURIComponent(to.hash.slice(1))}"`)) bad.push(`${page}: ${link} (no such heading)`);
    }
}
console.log(bad.length ? "Broken links:\n" + bad.join("\n") : `${count} links on ${pages.length} pages, all fine`);
process.exit(bad.length || !count ? 1 : 0);
