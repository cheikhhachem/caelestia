.pragma library

const KEY_LABELS = {
    ESCAPE: "Esc",
    RETURN: "Enter",
    ENTER: "Enter",
    COMMA: ",",
    PERIOD: ".",
    SEMICOLON: ";",
    APOSTROPHE: "'",
    GRAVE: "`",
    BACKSLASH: "\\",
    SLASH: "/",
    MINUS: "-",
    EQUAL: "=",
    PLUS: "+",
    SPACE: "Spc",
    TAB: "Tab",
    BACKSPACE: "BKSP",
    Backspace: "BKSP",
    DELETE: "Del",
    INSERT: "Ins",
    HOME: "Hm",
    END: "End",
    PRINT: "PrtSc",
    PAUSE: "Pause",
    SCROLL_LOCK: "ScrLk",
    LEFT: "←",
    RIGHT: "→",
    UP: "↑",
    DOWN: "↓",
    PAGE_UP: "PgUp",
    PAGE_DOWN: "PgDn",
    CAPSLOCK: "Caps",
    NUMLOCK: "Num",
    SUPER_L: "",
    SUPER_R: "",
    CATCHALL: "",
};

const MOD_LABELS = {
    Ctrl: "Ctrl",
    Super: "Super",
    Shift: "Shift",
    Alt: "Alt",
    Caps: "Caps",
};

function isBackspaceKey(key) {
    return String(key || "").toUpperCase().replace(/[\s_]/g, "") === "BACKSPACE";
}

function lookup(map, key) {
    if (!key) return "";
    if (isBackspaceKey(key)) return "BKSP";
    if (map[key]) return map[key];
    const upper = String(key).toUpperCase();
    if (map[upper]) return map[upper];
    const title = key.charAt(0).toUpperCase() + key.slice(1).toLowerCase();
    if (map[title]) return map[title];
    return "";
}

function formatMod(mod, extra) {
    return lookup(extra, mod) || lookup(MOD_LABELS, mod) || mod;
}

function formatKey(key, extra) {
    if (!key) return "";
    if (isBackspaceKey(key)) return "BKSP";
    const fromExtra = lookup(extra, key);
    if (fromExtra) return fromExtra;
    const fromLabels = lookup(KEY_LABELS, key);
    if (fromLabels) return fromLabels;
    if (key.startsWith("mouse:") || key.startsWith("mouse_") || key.startsWith("XF86"))
        return lookup(extra, key) || key;
    if (key.length === 1) return key;
    if (/^\d+$/.test(key)) return key === "1" ? "#" : key;
    if (key.length <= 3) return key;
    return key.charAt(0) + key.slice(1).toLowerCase();
}

function displayKey(key, extra) {
    return formatKey(key, extra);
}
