import { defineConfig } from "astro/config";
import starlight from "@astrojs/starlight";

export default defineConfig({
    site: "https://mythiumv.github.io",
    base: "/slosh-linux",
    trailingSlash: "always",
    // The pictures live in the repo's own screenshots/ and assets/
    vite: { server: { fs: { allow: [".."] } } },
    integrations: [starlight({
        title: "Slosh",
        description: "A liquid bar for KDE Plasma",
        favicon: "/favicon.svg",
        logo: { src: "../icons/slosh.svg", alt: "" },
        customCss: ["./src/styles/slosh.css"],
        // Slosh is dark, so there is nothing to pick
        components: { ThemeProvider: "./src/components/Nothing.astro", ThemeSelect: "./src/components/Nothing.astro" },
        expressiveCode: { themes: ["min-dark"], styleOverrides: { borderRadius: "1rem", frames: { shadowColor: "transparent" } } },
        social: [{ icon: "github", label: "GitHub", href: "https://github.com/mythiumv/slosh-linux" }],
        sidebar: [
            { label: "Start here", items: ["install", "uninstall", "first-steps"] },
            { label: "Using Slosh", items: ["bar", "quick-settings", "audio-lab", "tools", "profiles"] },
            { label: "Reference", items: ["shortcuts", "commands", "settings"] },
            { label: "Help", items: ["troubleshooting", "contributing"] }
        ]
    })]
});
