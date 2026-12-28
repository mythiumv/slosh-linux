.pragma library
// Every setting lives here once. The settings window, defaults, validation and
// search are all generated from this list.
// Types: bool, int, real, color, text, choice, font

const sections = [
    ["look", "Look"], ["motion", "Blob & motion"], ["walls", "Wallpapers"],
    ["layout", "Layout"], ["bar", "Position & size"], ["apps", "Apps"], ["system", "Tray & alerts"], ["clock", "Clock & weather"], ["custom", "Custom modules"],
    ["lab", "Audio Lab"], ["media", "Now playing"],
    ["quick", "Quick settings"], ["stats", "Telemetry"], ["tasks", "Task manager"], ["clips", "Clipboard & emoji"], ["switcher", "Alt+Tab"], ["snap", "Window snapping"],
    ["keys", "Shortcuts"], ["actions", "Actions"],
    ["profiles", "Profiles"]
];
// Name, icon and pages. One with a single page is that page.
const categories = [
    ["Appearance", "color-picker-symbolic", ["look", "motion", "walls"]],
    ["Bar", "window-symbolic", ["layout", "bar", "apps", "system", "clock", "custom"]],
    ["Sound", "audio-volume-high-symbolic", ["lab", "media"]],
    ["Tools", "tools-symbolic", ["quick", "stats", "tasks", "clips", "switcher", "snap"]],
    ["Control", "input-keyboard-symbolic", ["keys", "actions"]],
    ["Profiles", "user-symbolic", ["profiles"]]
];

// Audio Lab's own pages, and the groups on each
const tabs = [["sound", "Sound", ["Equalizer", "Tone", "Effects", "Sound Boost", "Boost limits"]], ["headphones", "Headphones", ["Headphones"]], ["apps", "Apps", ["App volumes"]], ["each", "App sounds", []],
    ["mic", "Microphone", ["Microphone effect", "Your own effect", "Share sound into the microphone", "Levels"]]];
const S = [];
// Shown by a page's own controls instead of as a row, but still found by search
function drawn(row) { return Object.assign(row, { drawn: true }); }
// `more` are the ones behind the group's More button
function add(section, group, rows, more) {
    for (const r of rows) S.push(Object.assign({ section: section, group: group }, r));
    for (const r of more ?? []) S.push(Object.assign({ section: section, group: group, more: true }, r));
}
function bool(key, label, def, hint) { return { key, label, type: "bool", def, hint }; }
function int(key, label, def, min, max, unit, hint) { return { key, label, type: "int", def, min, max, unit, hint }; }
function real(key, label, def, min, max, hint) { return { key, label, type: "real", def, min, max, hint }; }
function color(key, label, def, hint) { return { key, label, type: "color", def, hint }; }
function percent(key, label, def, min, max, hint) { return { key, label, type: "real", def, min, max, unit: "%", hint }; }
// How far a slider's minus and plus go
function step(s) {
    const size = s.max - s.min;
    return s.step ?? (s.unit === "%" ? 5 : s.type === "int" ? size >= 100 ? 5 : 1 : size >= 20 ? 0.5 : size >= 5 ? 0.1 : size >= 0.5 ? 0.05 : 0.01);
}
function text(key, label, def, hint) { return { key, label, type: "text", def, hint }; }
// An Audio Lab slider: `low` to `high`, or as far as its Boost limit goes. `far` is the most a limit can be.
function slider(key, label, def, low, high, far, unit, hint) { return { key, label, type: "real", def, min: low < 0 ? -far : low, max: far, low, high, step: unit === "%" ? 5 : 0.5, unit, hint }; }
function choice(key, label, def, options, hint) { return { key, label, type: "choice", def, options, hint }; }

add("look", "Accent", [
    choice("accentSource", "Accent from", "fixed", ["fixed", "wallpaper", "album art"]),
    color("accent", "Accent color", "#ffffff", "Bars, graphs, pins and the active desktop dot"),
    real("accentVivid", "Vividness", 1, 0, 2, "For accents taken from a picture")
]);
add("look", "Pills", [
    color("pillColor", "Pill color", "#202020"),
    real("pillOpacity", "Pill opacity", 1, 0, 1),
    int("corner", "Corner radius", 60, 0, 60, "px", "60 is fully round")
], [
    bool("pillGradient", "Gradient", false),
    color("pillColor2", "Second color", "#3a3a3a", "Used by the gradient"),
    bool("blur", "Blur behind pills", false, "Needs pill opacity below 1"),
    real("sheen", "Sheen", 0, 0, 1),
    int("borderWidth", "Border", 0, 0, 4, "px"),
    color("borderColor", "Border color", "#404040"),
    int("glow", "Glow", 0, 0, 24, "px"),
    color("glowColor", "Glow color", "#ffffff"),
    real("glowOpacity", "Glow strength", 0.3, 0, 1)
]);
add("walls", "Saved wallpapers", [
    text("wallDir", "Folder", "", "Empty is ~/Pictures/Wallpapers. Every wallpaper you use is kept there")
]);
add("walls", "fastfetch", [
    bool("wallFetch", "Match fastfetch to the wallpaper", false, "Colors its text and cuts its logo out of the wallpaper. Off brings back what you had")
]);
add("look", "Text and icons", [
    { key: "font", label: "Font", type: "font", def: "" },
    real("fontScale", "Text size", 1, 0.7, 1.6),
    bool("grayscale", "Black and white icons", true)
], [
    color("textColor", "Text color", "#ffffff"),
    color("dimColor", "Dim text color", "#9a9a9a"),
    real("iconSaturation", "Icon color", 0, 0, 1, "How much color stays in black and white mode"),
    real("iconOpacity", "Icon opacity", 1, 0.2, 1)
]);
add("look", "Panels", [
    color("panelColor", "Panel color", "#1b1b1b", "Launcher and telemetry")
], [
    color("cardColor", "Card color", "#2a2a2a"),
    real("panelOpacity", "Panel opacity", 1, 0.3, 1),
    int("panelCorner", "Panel corners", 24, 0, 40, "px")
]);
add("look", "Settings window", [], [
    bool("ownTitlebar", "Slosh titlebar", true, "Off brings back Plasma's"),
    choice("titleButtons", "Window buttons", "right", ["left", "right"])
]);

add("motion", "Feel", [
    bool("animations", "Animations", true),
    real("speed", "Speed", 1, 0.25, 3),
    int("bounce", "Bounce", 45, 0, 90, "%", "0 never overshoots, 90 is very wobbly")
], [
    int("spring", "Pill spring", 55, 20, 300, "ms"),
    int("wobble", "Pill stretch", 14, 0, 60, "%", "How much a pill thins while it stretches")
]);
add("motion", "Blob", [
    bool("blob", "Blob", true),
    color("blobColor", "Blob color", "#3a3a3a"),
    choice("blobHome", "Rests on", "focused app", ["focused app", "start", "nothing"])
], [
    bool("blobAccent", "Tint with accent", false),
    real("blobOpacity", "Blob opacity", 1, 0, 1),
    int("blobInset", "Blob inset", 4, 0, 20, "px", "Space above and below"),
    int("blobPad", "Blob padding", 0, -8, 16, "px", "Extra width around what it rests on"),
    int("blobLead", "Leading edge", 38, 10, 300, "ms", "The edge that goes first"),
    int("blobTrail", "Trailing edge", 70, 10, 500, "ms", "The edge that catches up"),
    int("blobThin", "Blob stretch", 16, 0, 60, "%", "How much it thins at speed"),
    int("press", "Press squeeze", 4, 0, 12, "px")
]);
add("motion", "Goo", [
    int("goo", "Goo", 6, 0, 14, "px", "How far shapes melt into each other. Pills close together limit it")
]);
add("motion", "Slingshot", [
    bool("slingshot", "Slingshot around the screen", true, "Only on long ways. Off always slides straight across")
], [
    int("slingshotDelay", "Delay", 200, 1, 2000, "ms", "How long the cursor must stay on the other side"),
    int("flight", "Flight time", 290, 120, 1200, "ms"),
    int("recoil", "Recoil", 1300, 0, 5000, "", "Kick given to the outermost pill")
]);

add("bar", "Position", [
    choice("edge", "Screen edge", "bottom", ["bottom", "top", "left", "right"]),
    text("screens", "Monitors", "", "Names such as DP-1, separated by commas. Empty means all"),
    int("thickness", "Bar size", 44, 28, 96, "px"),
    int("margin", "Gap to screen edge", 6, 0, 60, "px"),
    int("pillGap", "Gap between pills", 12, 0, 120, "px")
], [
    int("sideMargin", "Gap to the sides", 12, 0, 600, "px"),
    int("pillPad", "Padding inside pills", 10, 0, 40, "px"),
    int("moduleGap", "Gap between modules", 8, 0, 60, "px"),
    int("windowGap", "Gap to windows", 4, 0, 60, "px")
]);
add("bar", "Behavior", [
    choice("hide", "Visibility", "always", ["always", "auto-hide", "over windows"], "Over windows reserves no space"),
    int("hideDelay", "Hide after", 500, 0, 5000, "ms")
], [
    choice("layer", "Layer", "top", ["top", "overlay", "bottom"], "Overlay also covers fullscreen apps")
]);

add("apps", "Start", [
    text("startIcon", "Start icon", "archlinux-logo", "Icon name or a picture's full path")
], [
    bool("startClear", "Transparent start background", false, "Only the icon, without its pill. Works while Start has a pill of its own"),
    bool("startPlain", "One color", true, "Draws an icon in the text color. Pictures keep their colors"),
    int("startSize", "Start icon size", 24, 12, 64, "px"),
    int("launcherColumns", "Launcher columns", 5, 3, 9),
    int("launcherRows", "Launcher rows", 4, 2, 8)
]);
add("apps", "Search bar", [
    int("searchWidth", "Width", 220, 100, 600, "px"),
    bool("searchFiles", "Find files", true, "Uses Plasma's file index")
], [
    int("searchGrow", "Grows while typing", 80, 0, 400, "px"),
    text("searchHint", "Hint", "Search"),
    bool("searchBlob", "Blob on the search bar", true, "Off keeps its own background and hover effect"),
    choice("searchColors", "Colors", "slosh", ["slosh", "material", "accent"], "Material is its own purple-gray, accent makes a scheme from the accent color"),
    text("searchWeb", "Web search", "https://duckduckgo.com/?q=%s", "%s is what you typed. Empty turns it off")
]);
add("apps", "Window list", [
    text("pinned", "Pinned apps", "firefox,org.kde.dolphin", "Desktop file names, separated by commas"),
    int("iconSize", "Icon size", 26, 12, 72, "px"),
    bool("groupApps", "Group windows of one app", true),
    choice("indicator", "Running indicator", "dot", ["dot", "line", "none"]),
    bool("tooltips", "Tooltips", true)
], [
    int("iconGap", "Icon spacing", 16, 0, 60, "px"),
    bool("roundIcons", "Round icons", false),
    bool("thisDesktop", "Only this desktop", false),
    bool("thisScreen", "Only this monitor", false),
    bool("appTitles", "Show window titles", false),
    int("titleWidth", "Title width", 120, 40, 400, "px"),
    real("startZoom", "Start hover zoom", 1.08, 1, 1.6),
    real("hoverZoom", "Icon hover zoom", 1, 1, 1.6)
]);
add("apps", "Desktop dots", [], [
    int("dotSize", "Dot size", 6, 3, 16, "px"),
    int("dotGap", "Dot spacing", 10, 5, 30, "px"),
    bool("dotsAlways", "Show with one desktop", false)
]);

add("media", "Song", [
    bool("mediaHidden", "Hide the player", false, "The note button next to the tray does the same"),
    bool("mediaArt", "Album art", true),
    bool("mediaArtist", "Artist", true),
    bool("mediaButtons", "Controls", true),
    bool("mediaHidePaused", "Hide while paused", false)
], [
    bool("mediaSpin", "Spin the art while playing", false),
    int("mediaWidth", "Text width", 140, 60, 500, "px"),
    bool("mediaProgress", "Progress line", true),
    text("mediaPlayer", "Preferred player", "", "Part of its name, such as spotify or riff")
]);
add("media", "Visualizer", [
    int("vizBars", "Bars", 16, 4, 64, "", "For the module you can add under Layout")
], [
    int("vizBarWidth", "Bar width", 3, 1, 12, "px"),
    real("vizGain", "Gain", 1.4, 0.2, 6),
    bool("vizMirror", "Mirror", true)
]);

add("lab", "Equalizer", [
    drawn(bool("eqOn", "Equalizer", false, "For everything you hear. Off puts the sound back as it was")),
    drawn(text("eqGains", "Equalizer bands", "0,0,0,0,0,0,0,0,0,0", "dB for each band, separated by commas")),
    real("eqLevel", "Loudness", 0, -24, 12, "dB, on top of the bands"),
    drawn(text("eqSaved", "Your equalizer presets", "", "Name=0,0,... separated by semicolons"))
], [
    text("eqFreqs", "Bands", "31,62,125,250,500,1000,2000,4000,8000,16000", "Up to 20 frequencies in Hz, from low to high"),
    real("eqWidth", "Band width", 1.41, 0.3, 6, "Lower is wider"),
    int("eqRange", "Slider range", 12, 3, 24, "dB"),
]);
add("lab", "Tone", [
    drawn(slider("bassBoost", "Bass Boost", 0, 0, 100, 600, "%", "A layer of low end under the song")),
    drawn(slider("bass", "Bass", 0, -150, 150, 600, "%", "Everything below about 150 Hz")),
    drawn(slider("vocals", "Vocals", 0, -150, 150, 600, "%", "Presence and clarity of voices")),
    drawn(slider("treble", "Treble", 0, -150, 150, 600, "%", "Everything above about 5 kHz")),
    drawn(slider("strength", "Strength", 100, -150, 150, 600, "%", "How strongly the equalizer, Bass, Vocals and Treble act. 0 is none, below 0 turns them around"))
]);
add("lab", "Effects", [
    drawn(slider("distortion", "Distortion", 0, 0, 100, 600, "%", "A dirty copy under the clean song")),
    drawn(slider("pitch", "Pitch", 0, -12, 12, 24, "st", "Semitones, at the same speed. Delays the sound a little, which videos can show")),
    drawn(slider("reverb", "Reverb", 0, 0, 100, 600, "%", "A room around the song, which stays as it is")),
    drawn(slider("echo", "Echo", 0, 0, 100, 600, "%", "Comes back every 0.3 seconds")),
    drawn(slider("room", "Room size", 50, 0, 100, 100, "%", "Of the reverb. 50 rings for about half a second, 100 for four")),
    drawn(slider("damping", "Damping", 0, 0, 100, 100, "%", "Soft walls take the highs out of the reverb")),
    drawn(choice("outFx", "Output effect", "none", ["none", "slowed style", "nightcore style", "8D", "vinyl", "radio", "concert hall", "next room", "underwater"], "For everything you hear")),
    drawn(text("labBoosts", "Boosted sliders", "", "Sliders whose Boost is on, separated by commas")),
    drawn(text("labSaved", "Your Audio Lab presets", "", ""))
]);
add("lab", "Sound Boost", [
    drawn(bool("boostOn", "Sound Boost", false, "Lets the volume go up to 400%. A limiter keeps it from clipping")),
    drawn(real("boostAt", "Boosted volume", 100, 100, 400))
]);
add("lab", "Headphones", [
    drawn(text("headphones", "Headphone profile", "", "Evens out your headphones, with profiles of the AutoEQ project"))
]);
add("lab", "Boost limits", [], [
    int("bassBoostLimit", "Bass Boost", 400, 100, 600, "%"),
    int("bassLimit", "Bass", 400, 150, 600, "%"),
    int("vocalsLimit", "Vocals", 400, 150, 600, "%"),
    int("trebleLimit", "Treble", 400, 150, 600, "%"),
    int("strengthLimit", "Strength", 400, 150, 600, "%"),
    int("distortionLimit", "Distortion", 400, 100, 600, "%"),
    int("reverbLimit", "Reverb", 400, 100, 600, "%"),
    int("echoLimit", "Echo", 400, 100, 600, "%"),
    int("pitchLimit", "Pitch", 24, 12, 24, "semitones")
]);
add("lab", "App volumes", [
    bool("quickMixer", "App volumes in quick settings", true, "Under Volume")
]);
add("lab", "Microphone effect", [
    drawn(choice("micFx", "Effect", "none", ["none", "potato", "microwave", "walkie-talkie", "robot", "underwater", "phone", "your own"], "Every app that listens to your microphone hears it")),
    percent("fxAmount", "Strength", 100, 0, 100, "How much of it replaces your plain voice")
], [
    percent("fxGain", "Voice loudness", 100, 0, 400)
]);
add("lab", "Your own effect", [
    int("fxLow", "Cut below", 80, 0, 2000, "Hz", "0 cuts nothing"),
    int("fxHigh", "Cut above", 20000, 500, 20000, "Hz"),
    real("fxDrive", "Drive", 1, 1, 40, "Pushes the voice into the limit below"),
    real("fxClip", "Limit", 1, 0.05, 1, "Lower is harsher")
], [
    int("fxRing", "Robot", 0, 0, 400, "Hz", "0 is off"),
    real("fxWobble", "Wobble", 0, 0, 20, "Times a second. 0 is off"),
    real("fxDepth", "Wobble depth", 0.35, 0, 1),
    int("fxHumHz", "Hum pitch", 50, 20, 400, "Hz"),
    real("fxHum", "Hum", 0, 0, 0.2)
]);
add("lab", "Share sound into the microphone", [
    drawn(bool("shareOn", "Share app sound", false, "Others hear the apps you pick along with your voice")),
    drawn(text("shareApps", "Shared apps", "", "Program names, separated by commas")),
    percent("shareLevel", "Loudness of the apps", 100, 0, 200),
    percent("shareVoice", "Loudness of your voice", 100, 0, 200)
]);
add("lab", "Levels", [
    percent("micMax", "Highest microphone volume", 100, 100, 500, "Above 100 boosts a quiet microphone"),
    drawn(int("micLockAt", "Locked microphone volume", 100, 0, 500, "%"))
], [
    bool("micLock", "Lock the microphone volume", false, "Puts it back when an app changes it")
]);

add("stats", "Pill", [
    text("statPins", "Pinned stats", "cpu,gpu,ram", "cpu, gpu, ram, vram, net, disk"),
    choice("statBars", "Bars", "below", ["right", "below", "left", "above", "none"]),
    int("statInterval", "Refresh", 1000, 250, 10000, "ms")
], [
    bool("statDetail", "Second line", true)
]);
add("stats", "Panel", [
    text("statCards", "Cards", "cpu,gpu,ram,vram,net,disk,top cpu,top ram", "Shown in this order"),
    int("statColumns", "Columns", 2, 1, 4)
], [
    int("statHistory", "Graph length", 45, 15, 240, "", "Readings it shows"),
    real("graphFill", "Graph fill", 0.25, 0, 1),
    int("graphLine", "Graph line", 2, 1, 5, "px"),
    int("statWarn", "Warn above", 90, 50, 101, "%", "101 turns it off"),
    color("warnColor", "Warning color", "#ff5c5c"),
    text("monitorApp", "Task manager", "", "A command to open instead of Slosh's own")
]);
add("tasks", "Window", [
    choice("tasksPage", "Opens on", "processes", ["processes", "performance", "last used"]),
    bool("tasksGroups", "Group by kind", true, "Apps, background processes and system processes"),
    choice("tasksSort", "Sort by", "cpu", ["name", "cpu", "memory", "disk", "gpu"]),
    choice("tasksCpu", "CPU percent", "whole PC", ["whole PC", "one core"], "Whole PC ends at 100, as on Windows")
], [
    int("tasksEvery", "Refresh", 1000, 500, 10000, "ms", "It reads nothing while the window is closed"),
    bool("tasksTree", "Put an app's processes under it", true),
    text("tasksColumns", "Columns", "cpu,memory,disk,gpu", "cpu, memory, disk, gpu, threads, pid, user"),
    bool("tasksHeat", "Shade busy cells", true),
    bool("tasksConfirm", "Ask before ending system processes", true)
]);

add("clock", "Clock", [
    text("clockFormat", "Time", "HH:mm", "HH:mm, h:mm AP, HH:mm:ss"),
    text("dateFormat", "Date", "dd-MMM-yy", "Empty hides it"),
    int("clockSize", "Time size", 11, 7, 30, "px")
], [
    int("dateSize", "Date size", 10, 7, 30, "px"),
    bool("clockBold", "Bold time", false)
]);
add("clock", "Timer", [
    int("timerMinutes", "Starts at", 10, 1, 600, "min", "The timer is in the calendar"),
    bool("timerSound", "Sound when it ends", true)
]);
add("clock", "Weather", [
    text("weatherPlace", "City", "", "Empty turns weather off. The name is sent to open-meteo.com"),
    choice("weatherUnit", "Unit", "celsius", ["celsius", "fahrenheit"])
], [
    int("weatherEvery", "Refresh", 30, 10, 240, "min")
]);

add("system", "Tray", [
    bool("trayArrow", "Tuck icons behind an arrow", true),
    bool("trayViz", "Small visualizer", true, "Next to the arrow while something plays. A click opens Audio Lab"),
    text("trayKeep", "Always on the bar", "", "Parts of names, separated by commas. Ctrl+click an icon does the same"),
    choice("trayStyle", "Icon look", "one color", ["one color", "original"], "Original still follows black and white icons")
], [
    int("trayIconSize", "Icon size", 18, 10, 48, "px"),
    int("trayArrowSize", "Arrow size", 11, 6, 40, "px"),
    int("trayGap", "Icon spacing", 12, 0, 40, "px"),
    int("trayVizBars", "Visualizer bars", 7, 3, 24),
    text("trayHidden", "Never show", "", "Parts of names, separated by commas")
]);
add("system", "Notifications", [
    bool("notices", "Show notifications", true, "Only when Plasma's own panel is gone; until then Plasma shows them"),
    bool("noticeQuiet", "Do not disturb", false, "Only urgent ones come through"),
    int("noticeTime", "Stay for", 6, 2, 60, "s", "Pointing at one keeps it open")
], [
    bool("noticeGame", "Quiet in fullscreen", true, "Games and films. What came in meanwhile waits in the calendar"),
    int("noticeMax", "Most at once", 4, 1, 8),
    choice("noticeSide", "Side", "right", ["left", "right"])
]);
add("system", "Sound", [
    bool("levels", "Slosh's volume and brightness popup", false, "Instead of Plasma's, whose other small messages go away with it"),
    int("volumeMax", "Highest volume", 100, 50, 400, "%", "Above 100 boosts, and can distort")
], [
    int("volumeStep", "Volume step", 5, 1, 20, "%"),
    bool("volumeText", "Show percentage", true, "On the Volume module, which you can add under Layout")
]);

add("system", "Updates", [
    choice("updates", "Tell me about updates to", "Slosh and system", ["Slosh and system", "Slosh", "nothing"], "Asks github.com and your package mirrors once a day. Nothing is installed by itself")
]);

add("quick", "Popup", [
    text("quickItems", "Shows", "volume,brightness,network,bluetooth,night,quiet,awake,power", "The plus button in the popup changes this too"),
    int("quickWidth", "Width", 340, 260, 700, "px"),
    int("quickColumns", "Columns", 2, 1, 4),
    bool("quickNotes", "Second line", true),
    choice("sliderPills", "Pills on sliders", "name and number", ["name and number", "number", "none"], "Behind the words, in your Pill color. The number's is on the volume popup too")
]);
add("quick", "Screen", [
    int("vibrance", "Digital vibrance", 50, 0, 100, "%", "NVIDIA cards. 50 is the normal picture, 100 the strongest, 0 gray")
]);

add("switcher", "Window switcher", [
    bool("switcher", "Slosh's Alt+Tab", true, "Off brings back the one you had before"),
    choice("switcherStyle", "Style", "previews", ["previews", "icons"]),
    int("switcherSize", "Preview size", 260, 140, 520, "px", "Shrinks by itself when many windows are open"),
    int("switcherIcon", "Icon size", 104, 56, 220, "px", "For the icons style"),
    bool("switcherNames", "Window names", true)
], [
    bool("switcherPeek", "Show the chosen window behind it", false, "Hides everything else while you hold Alt, the bar too"),
    bool("switcherClose", "Close windows from it", true, "With its cross, a middle click or Delete")
]);

add("snap", "Snapping", [
    bool("snap", "Snap windows where you drop them", false, "At the edges and corners of the screen. Nothing shows while you drag. Takes the place of Plasma's own"),
    int("snapNear", "How close", 24, 2, 200, "px", "Between the pointer and the edge"),
    int("snapSplit", "Left side", 50, 20, 80, "%", "The right side gets the rest"),
    int("snapGap", "Space around windows", 0, 0, 60, "px"),
    choice("snapTop", "At the top", "maximize", ["maximize", "upper half", "nothing"])
], [
    bool("snapCorners", "Corners", true, "A quarter of the screen each"),
    int("snapRow", "Upper corners", 50, 20, 80, "%", "The lower ones get the rest"),
    bool("snapBack", "Old size comes back", true, "When you drag it away again")
]);

add("keys", "Super key", [
    bool("superKeys", "Super shortcuts", true, "Other keys can be set in System Settings > Shortcuts > Slosh. Off gives them back to Plasma"),
    choice("superAlone", "Super opens", "search", ["search", "launcher", "quick settings", "nothing"]),
    bool("superSearch", "Super+S searches", true),
    bool("superApps", "Super+1 to 9 for pinned apps", true, "Opens the app, or brings its window to the front"),
    bool("superDesktops", "Super+Shift+1 to 9 for desktops", true)
]);
add("keys", "Virtual desktops", [
    int("desktopCount", "How many", 0, 0, 9, "", "0 leaves them as they are in Plasma")
]);
add("keys", "Other shortcuts", [
    bool("superClips", "Super+V for the clipboard", true),
    bool("superEmoji", "Super+. for emoji", true),
    bool("superWalls", "Super+Shift+W for your wallpapers", true),
    bool("keyTasks", "Ctrl+Shift+Esc for the task manager", true)
], [
    bool("superCalendar", "Super+N for the calendar and notifications", true)
]);

add("clips", "Pasting", [
    bool("autoPaste", "Paste by itself", true, "Puts what you pick right into the app you were in. Off only copies")
], [
    int("pasteDelay", "Wait before pasting", 60, 0, 1000, "ms", "Raise it if an app misses the paste"),
    text("pasteTerminals", "Terminals", "kitty,konsole,alacritty,foot,wezterm,ghostty,yakuake", "Apps that paste with Ctrl+Shift+V")
]);
add("clips", "Clipboard history", [
    bool("clipsOn", "Keep a history", true, "Passwords marked as secret by their app are left out"),
    int("clipsMax", "Entries", 50, 5, 500, "", "Pinned ones do not count"),
    bool("clipsImages", "Keep pictures", true)
], [
    int("clipsWidth", "Width", 380, 280, 800, "px"),
    int("clipsRows", "Rows", 8, 3, 16)
]);
add("clips", "Emoji", [
    choice("emojiTone", "Skin tone", "none", ["none", "light", "medium-light", "medium", "medium-dark", "dark"]),
    bool("emojiStay", "Stay open after picking", false)
], [
    int("emojiSize", "Size", 28, 18, 56, "px"),
    int("emojiColumns", "Columns", 9, 5, 16),
    int("emojiRows", "Rows", 6, 3, 12),
    int("emojiRecent", "Recent ones", 27, 0, 100)
]);
const actionNames = ["nothing", "launcher", "settings", "telemetry", "quick settings", "play or pause", "next song", "previous song",
    "open player", "volume up", "volume down", "mute", "next desktop", "previous desktop", "overview",
    "show desktop", "krunner", "search", "clipboard", "emoji", "wallpapers", "calendar", "lock screen", "task manager", "sound settings", "command"];

// Default action of each place and gesture
const actionPlaces = {
    start: { left: "launcher", middle: "overview", right: "settings", up: "nothing", down: "nothing" },
    desktops: { left: "nothing", middle: "overview", right: "settings", up: "previous desktop", down: "next desktop" },
    title: { left: "overview", middle: "nothing", right: "settings", up: "nothing", down: "nothing" },
    media: { left: "open player", middle: "play or pause", right: "nothing", up: "volume up", down: "volume down" },
    visualizer: { left: "play or pause", middle: "nothing", right: "nothing", up: "volume up", down: "volume down" },
    stats: { left: "telemetry", middle: "task manager", right: "settings", up: "volume up", down: "volume down" },
    quick: { left: "quick settings", middle: "mute", right: "settings", up: "volume up", down: "volume down" },
    volume: { left: "mute", middle: "nothing", right: "sound settings", up: "volume up", down: "volume down" },
    clock: { left: "calendar", middle: "nothing", right: "settings", up: "nothing", down: "nothing" },
    weather: { left: "nothing", middle: "nothing", right: "settings", up: "nothing", down: "nothing" },
    battery: { left: "nothing", middle: "nothing", right: "settings", up: "nothing", down: "nothing" },
    settings: { left: "settings", middle: "nothing", right: "nothing", up: "nothing", down: "nothing" }
};
const gestures = [["left", "Click"], ["middle", "Middle click"], ["right", "Right click"], ["up", "Scroll up"], ["down", "Scroll down"]];

const modules = [["start", "Start"], ["search", "Search"], ["tasks", "Apps"], ["desktops", "Desktop dots"],
    ["title", "Window title"], ["media", "Now playing"], ["visualizer", "Visualizer"], ["stats", "Telemetry"],
    ["weather", "Weather"], ["tray", "Tray"], ["player", "Player button"], ["quick", "Quick settings"], ["volume", "Volume"], ["battery", "Battery"], ["clock", "Clock"],
    ["settings", "Settings"]];

// Values without a plain control of their own
const extra = {
    layout: { start: [["start"], ["search", "tasks", "desktops"]], center: [["media"]], end: [["stats"], ["tray", "player", "quick", "clock"]] },
    actions: {},
    custom: []
};

const motionPresets = {
    "Slosh": {},
    "Calm": { bounce: 10, spring: 75, blobLead: 52, blobTrail: 85, goo: 5, recoil: 500 },
    "Jelly": { bounce: 75, spring: 70, blobLead: 48, blobTrail: 100, goo: 9, wobble: 30, blobThin: 28, recoil: 2200 },
    "Honey": { bounce: 15, spring: 120, blobLead: 75, blobTrail: 190, goo: 11, flight: 520, wobble: 35, blobThin: 34 },
    "Snappy": { bounce: 25, spring: 35, blobLead: 22, blobTrail: 40, goo: 5, flight: 200, slingshotDelay: 80 },
    "Off": { animations: false }
};
const themes = {
    "Mono": {},
    "Glass": { pillColor: "#101014", pillOpacity: 0.55, blur: true, borderWidth: 1, borderColor: "#30ffffff", sheen: 0.35, blobColor: "#ffffff", blobOpacity: 0.16, panelOpacity: 0.85 },
    "Paper": { pillColor: "#f2f0ec", blobColor: "#d8d4cc", textColor: "#1a1a1a", dimColor: "#6d6a65", accent: "#1a1a1a", panelColor: "#f2f0ec", cardColor: "#e4e1db", borderColor: "#c9c5bd" },
    "Cachy": { pillColor: "#10201e", blobColor: "#1d4a43", accent: "#00d1a4", dimColor: "#83a8a1", panelColor: "#0d1a18", cardColor: "#152a27", grayscale: false },
    "Ember": { pillColor: "#1e1614", blobColor: "#5a2a18", accent: "#ff7a3c", dimColor: "#a8948c", panelColor: "#191210", cardColor: "#2a1f1b", glow: 10, glowColor: "#ff7a3c" },
    "Chameleon": { accentSource: "wallpaper", blobAccent: true, blobOpacity: 0.45 }
};

const byKey = {};
for (const s of S) byKey[s.key] = s;

// Settings that do nothing until another one is set, and what to do first
function need(keys, first, test) { for (const k of keys.split(" ")) byKey[k].needs = { first: first, test: test }; }
need("accentVivid", "Take the accent from the wallpaper or album art first", v => v.accentSource !== "fixed");
need("pillColor2", "Turn on Gradient first", v => v.pillGradient);
need("blur", "Set Pill opacity below 1 first", v => v.pillOpacity < 1);
need("borderColor", "Set a Border first", v => v.borderWidth > 0);
need("glowColor glowOpacity", "Set a Glow first", v => v.glow > 0);
need("iconSaturation", "Turn on Black and white icons first", v => v.grayscale);
need("speed bounce spring wobble blobLead blobTrail slingshot", "Turn on Animations first", v => v.animations);
need("blobHome blobAccent blobOpacity blobInset blobPad blobThin press", "Turn on Blob first", v => v.blob);
need("slingshotDelay flight recoil", "Turn on Slingshot and Animations first", v => v.slingshot && v.animations);
need("hideDelay", "Set Visibility to auto-hide or over windows first", v => v.hide !== "always");
need("windowGap", "Set Visibility to always first", v => v.hide === "always");
need("startPlain", "Only for an icon name, not for a picture", v => !v.startIcon.includes("/"));
need("trayVizBars", "Turn on Small visualizer first", v => v.trayViz);
need("titleWidth", "Turn on Show window titles, or add Window title under Layout", v => v.appTitles || JSON.stringify(v.layout).includes('"title"'));
need("mediaArt mediaArtist mediaWidth mediaButtons mediaProgress mediaHidePaused", "Turn off Hide the player first", v => !v.mediaHidden);
need("mediaSpin", "Needs the player, Album art and Animations", v => !v.mediaHidden && v.mediaArt && v.animations);
need("eqLevel", "Turn on the Equalizer first", v => v.eqOn);
need("fxAmount", "Pick a microphone effect first", v => v.micFx !== "none");
need("fxLow fxHigh fxDrive fxClip fxRing fxWobble fxDepth fxHumHz fxHum", "Pick the microphone effect Your own first", v => v.micFx === "your own");
need("shareLevel shareVoice", "Turn on Share sound into the microphone first", v => v.shareOn);
need("weatherUnit weatherEvery", "Enter a City first", v => v.weatherPlace !== "");
need("trayKeep trayArrowSize", "Turn on Tuck icons behind an arrow first", v => v.trayArrow);
need("noticeQuiet noticeGame noticeTime noticeMax noticeSide", "Turn on Show notifications first", v => v.notices);
need("switcherStyle switcherNames switcherPeek switcherClose", "Turn on Slosh's Alt+Tab first", v => v.switcher);
need("switcherSize", "Set Style to previews first", v => v.switcher && v.switcherStyle === "previews");
need("switcherIcon", "Set Style to icons first", v => v.switcher && v.switcherStyle === "icons");
need("superAlone superSearch superApps superDesktops superClips superEmoji superWalls superCalendar keyTasks", "Turn on Super shortcuts first", v => v.superKeys);
need("snapNear snapSplit snapGap snapTop snapCorners snapBack", "Turn on Snap windows first", v => v.snap);
need("snapRow", "Turn on Snap windows and Corners first", v => v.snap && v.snapCorners);
need("pasteDelay pasteTerminals emojiStay", "Turn on Paste by itself first", v => v.autoPaste);
need("clipsMax clipsImages", "Turn on Keep a history first", v => v.clipsOn);

// Text to base64 and back. Qt's own functions for it are on their way out.
const LETTERS = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
function pack(text) {
    const bytes = unescape(encodeURIComponent(text));
    let out = "";
    for (let i = 0; i < bytes.length; i += 3) {
        const n = bytes.charCodeAt(i) << 16 | (bytes.charCodeAt(i + 1) || 0) << 8 | (bytes.charCodeAt(i + 2) || 0);
        for (let k = 0; k < 4; k++) out += i + k > bytes.length ? "=" : LETTERS[n >> 18 - 6 * k & 63];
    }
    return out;
}
function unpack(code) {
    let bits = 0, n = 0, bytes = "";
    for (const c of code.replace(/=+$/, "")) {
        n = (n << 6 | LETTERS.indexOf(c)) & 0xffff;
        bits += 6;
        if (bits >= 8) { bits -= 8; bytes += String.fromCharCode(n >> bits & 255); }
    }
    return decodeURIComponent(escape(bytes));
}

// What a look to share is made of: how Slosh looks and moves. Nothing that is a habit, a
// folder, a place, a command or tied to this computer.
const lookKeys = new Set(["layout", ...S.filter(s => ["look", "motion", "bar"].includes(s.section)).map(s => s.key),
    ..."startClear startPlain startSize startZoom hoverZoom searchWidth searchBlob searchColors iconSize iconGap roundIcons indicator dotSize dotGap dotsAlways appTitles titleWidth".split(" "),
    ..."clockFormat dateFormat clockSize dateSize clockBold mediaArt mediaArtist mediaButtons mediaSpin mediaWidth mediaProgress vizBars vizBarWidth vizMirror".split(" "),
    ..."trayStyle trayIconSize trayArrowSize trayGap quickWidth quickColumns quickNotes sliderPills".split(" ")]);
for (const k of "screens layer hide hideDelay animations ownTitlebar titleButtons".split(" ")) lookKeys.delete(k);
// Only those, and only where they differ from the defaults. Other people do not have your custom modules.
function lookOf(values) {
    const all = clean(values), out = {};
    for (const k in all) if (lookKeys.has(k)) out[k] = all[k];
    if (out.layout) {
        const own = out.layout, side = s => own[s].map(p => p.filter(m => !m.startsWith("custom:"))).filter(p => p.length);
        out.layout = { start: side("start"), center: side("center"), end: side("end") };
    }
    return out;
}

function works(s, v) { return !s.needs || s.needs.test(v); }
function name(section) { return sections.find(s => s[0] === section)?.[1] ?? ""; }
function category(section) { return categories.find(c => c[2].includes(section)); }
// Where a setting is, for search: Bar › Apps › Window list
function path(section, group) { return [category(section)[0], name(section), group].filter((p, i, all) => p && p !== all[i - 1]).join(" › "); }
function groups(section) { return [...new Set(S.filter(s => s.section === section && !s.drawn).map(s => s.group))]; }
// The rows of a group: the main ones, all of them once it is open, and any that is changed or in `kept`
function rows(section, group, v, open, kept) {
    return S.filter(s => s.section === section && s.group === group && !s.drawn
        && (v[s.key] !== s.def || kept?.[s.key] || works(s, v) && (open || !s.more)));
}
function find(words) {
    return S.filter(s => [s.label, s.hint, s.group, s.key, name(s.section)].join(" ").toLowerCase().includes(words));
}

function copy(v) { return JSON.parse(JSON.stringify(v)); }

function defaults() {
    const d = copy(extra);
    for (const s of S) d[s.key] = s.def;
    return d;
}

function validLayout(l) {
    const clean = side => (Array.isArray(l[side]) ? l[side] : [])
        .map(p => Array.isArray(p) ? p.filter(m => typeof m === "string") : []).filter(p => p.length);
    return { start: clean("start"), center: clean("center"), end: clean("end") };
}

// Returns a usable value, or undefined when it cannot be repaired.
function check(key, v) {
    if (key === "layout") return v && typeof v === "object" ? validLayout(v) : undefined;
    if (key === "actions") return v && typeof v === "object" && !Array.isArray(v) ? v : undefined;
    if (key === "custom") return Array.isArray(v) ? v.filter(c => c && typeof c.name === "string" && c.name) : undefined;
    const s = byKey[key];
    if (!s) return undefined;
    switch (s.type) {
    case "bool": return typeof v === "boolean" ? v : undefined;
    case "int": case "real": {
        if (typeof v !== "number" || !isFinite(v)) return undefined;
        const n = Math.min(Math.max(v, s.min), s.max);
        return s.type === "int" ? Math.round(n) : n;
    }
    case "color": return typeof v === "string" && /^#([0-9a-f]{6}|[0-9a-f]{8})$/i.test(v) ? v.toLowerCase() : undefined;
    case "choice": return s.options.includes(v) ? v : undefined;
    default: return typeof v === "string" ? v : undefined;
    }
}

// Keeps only valid values that differ from the defaults.
function clean(values) {
    const d = defaults(), out = {};
    for (const k in values) {
        const v = k in d ? check(k, values[k]) : undefined;
        if (v !== undefined && JSON.stringify(v) !== JSON.stringify(d[k])) out[k] = v;
    }
    return out;
}
