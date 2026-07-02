#!/usr/bin/env python3
"""Parse Hyprland keybinds from config files and enrich hyprctl binds -j output."""

from __future__ import annotations

import json
import os
import re
import subprocess
import sys
from pathlib import Path
from typing import Any

MOD_MASK = {
    "shift": 1,
    "caps": 2,
    "ctrl": 4,
    "control": 4,
    "alt": 8,
    "mod2": 16,
    "mod3": 32,
    "super": 64,
    "mod5": 128,
}

KEY_NORMALIZE = {
    "return": "RETURN",
    "enter": "RETURN",
    "escape": "ESCAPE",
    "backspace": "BACKSPACE",
    "delete": "DELETE",
    "space": "SPACE",
    "tab": "TAB",
    "comma": "COMMA",
    "period": "PERIOD",
    "slash": "SLASH",
    "backslash": "BACKSLASH",
    "minus": "MINUS",
    "equal": "EQUAL",
    "plus": "PLUS",
    "grave": "GRAVE",
    "semicolon": "SEMICOLON",
    "apostrophe": "APOSTROPHE",
    "left": "LEFT",
    "right": "RIGHT",
    "up": "UP",
    "down": "DOWN",
    "page_up": "PAGE_UP",
    "page_down": "PAGE_DOWN",
    "home": "HOME",
    "end": "END",
    "insert": "INSERT",
    "print": "PRINT",
}

HIDDEN_KEYS = {"SUPER_L", "SUPER_R", "CATCHALL"}
HIDDEN_DISPATCHERS = {"submap"}
HIDDEN_ARGS = {
    "caelestia:launcherinterrupt",
    "caelestia:launcherInterrupt",
}

BIND_PREFIX_RE = re.compile(r"^bind[a-z]*\s*=", re.IGNORECASE)
VAR_RE = re.compile(r"^\$([A-Za-z0-9_]+)\s*=\s*(.+)$")
SOURCE_RE = re.compile(r"^source\s*=\s*(.+)$", re.IGNORECASE)
COMMENT_RE = re.compile(r"\s+#\s*(.+?)\s*$")


def expand_path(raw: str, hypr_dir: Path) -> Path:
    text = raw.strip().strip('"').strip("'")
    text = text.replace("$hypr", str(hypr_dir))
    text = text.replace("$hl", str(hypr_dir / "hyprland"))
    text = text.replace("$cConf", str(Path.home() / ".config" / "caelestia"))
    text = os.path.expanduser(text)
    return Path(text)


def normalize_key(key: str) -> str:
    key = key.strip()
    if not key:
        return key
    if key.startswith("mouse:") or key.startswith("mouse_"):
        return key.lower()
    lowered = key.lower().replace(" ", "_")
    if lowered in KEY_NORMALIZE:
        return KEY_NORMALIZE[lowered]
    if re.fullmatch(r"[a-z0-9_]+", lowered):
        return lowered.upper()
    return key.upper()


def parse_modmask(mod_text: str) -> int:
    mask = 0
    for part in re.split(r"[+,]", mod_text):
        token = part.strip().lower()
        if not token:
            continue
        mask |= MOD_MASK.get(token, 0)
    return mask


def split_bind_args(body: str) -> list[str]:
    parts: list[str] = []
    current: list[str] = []
    in_quote = False
    quote = ""
    for ch in body:
        if in_quote:
            current.append(ch)
            if ch == quote:
                in_quote = False
            continue
        if ch in "\"'":
            in_quote = True
            quote = ch
            current.append(ch)
            continue
        if ch == ",":
            parts.append("".join(current).strip())
            current = []
            continue
        current.append(ch)
    if current:
        parts.append("".join(current).strip())
    return parts


def humanize_var(name: str) -> str:
    text = name.removeprefix("kb")
    text = re.sub(r"([a-z])([A-Z])", r"\1 \2", text)
    return text.replace("_", " ").strip() or name


def humanize_dispatcher(dispatcher: str, arg: str) -> str:
    arg = (arg or "").strip()
    if dispatcher == "global" and arg.startswith("caelestia:"):
        action = arg.split(":", 1)[1]
        action = re.sub(r"([a-z])([A-Z])", r"\1 \2", action)
        return action.replace("_", " ").replace("-", " ").strip().title()
    if dispatcher == "exec":
        return Path(arg.split()[0]).name if arg else "Run command"
    if dispatcher in {"killactive", "togglefloating", "fullscreen", "pin", "movetoworkspace", "workspace"}:
        label = dispatcher.replace("move", "move ").replace("toggle", "toggle ")
        if arg:
            return f"{label} {arg}".strip()
        return label.title()
    if arg:
        return f"{dispatcher} {arg}".strip()
    return dispatcher


def category_from_comment(line: str) -> str | None:
    stripped = line.strip()
    if not stripped.startswith("#"):
        return None
    text = stripped.lstrip("#").strip()
    if not text or text.startswith("###"):
        return None
    if "=" in text:
        return None
    if len(text) > 40 or "(" in text or "same as" in text.lower():
        return None
    text = re.sub(r"^#+\s*", "", text)
    return text.strip()


def is_bind_file(path: Path) -> bool:
    name = path.name.lower()
    return name in {"keybinds.conf", "hypr-user.conf"} or "keybind" in name


def bind_dict(modmask: int, key: str, dispatcher: str, arg: str, description: str) -> dict[str, Any]:
    return {
        "locked": False,
        "mouse": dispatcher == "mouse",
        "release": False,
        "repeat": False,
        "longPress": False,
        "non_consuming": False,
        "auto_consuming": False,
        "has_description": bool(description),
        "modmask": modmask,
        "submap": "",
        "submap_universal": "false",
        "key": key,
        "keycode": 0,
        "catch_all": key.upper() == "CATCHALL",
        "description": description,
        "dispatcher": dispatcher,
        "arg": arg,
    }


def format_description(category: str, description: str) -> str:
    description = description.strip()
    category = category.strip()
    if not description:
        return ""
    if ":" in description:
        return description
    if category:
        return f"{category}: {description}"
    return description


def resolve_mod_key(mod_raw: str, key_raw: str, variables: dict[str, str]) -> tuple[int, str]:
    mod_raw = mod_raw.strip()
    key_raw = key_raw.strip()

    if mod_raw.startswith("$"):
        expanded = variables.get(mod_raw[1:], mod_raw)
        if "," in expanded:
            mod_part, key_part = [p.strip() for p in expanded.split(",", 1)]
            return parse_modmask(mod_part), normalize_key(key_part)
        if key_raw:
            return parse_modmask(expanded), normalize_key(key_raw)
        return parse_modmask(expanded), normalize_key(key_raw)

    if key_raw.startswith("$"):
        expanded = variables.get(key_raw[1:], key_raw)
        if "," in expanded:
            mod_part, key_part = [p.strip() for p in expanded.split(",", 1)]
            return parse_modmask(mod_part), normalize_key(key_part)
        return parse_modmask(mod_raw), normalize_key(expanded)

    return parse_modmask(mod_raw), normalize_key(key_raw)


def collect_source_files(entry: Path, hypr_dir: Path, seen: set[Path]) -> list[Path]:
    if entry in seen or not entry.exists():
        return []
    seen.add(entry)
    files = [entry]
    for line in entry.read_text(encoding="utf-8", errors="replace").splitlines():
        match = SOURCE_RE.match(line.strip())
        if not match:
            continue
        files.extend(collect_source_files(expand_path(match.group(1), hypr_dir), hypr_dir, seen))
    return files


def parse_config_files(hypr_conf: Path) -> tuple[dict[tuple[int, str, str, str], str], list[str]]:
    hypr_dir = hypr_conf.parent
    variables: dict[str, str] = {}
    descriptions: dict[tuple[int, str, str, str], str] = {}
    categories: list[str] = []
    current_category = ""

    for path in collect_source_files(hypr_conf, hypr_dir, set()):
        parse_binds = is_bind_file(path)
        file_category = "User" if path.name == "hypr-user.conf" else ""

        for raw_line in path.read_text(encoding="utf-8", errors="replace").splitlines():
            line = raw_line.strip()
            if not line or line.startswith("##"):
                continue

            if parse_binds:
                category = category_from_comment(line)
                if category:
                    current_category = category
                    if category not in categories:
                        categories.append(category)
            elif file_category:
                current_category = file_category

            var_match = VAR_RE.match(line)
            if var_match:
                variables[var_match.group(1)] = var_match.group(2).strip()
                continue

            if not parse_binds or not BIND_PREFIX_RE.match(line):
                continue

            body = line.split("=", 1)[1].strip()
            inline_comment = ""
            comment_match = COMMENT_RE.search(body)
            if comment_match:
                inline_comment = comment_match.group(1).strip()
                body = body[: comment_match.start()].strip()

            parts = split_bind_args(body)
            if len(parts) < 3:
                continue

            is_bindd = line.lower().startswith("bindd")
            if is_bindd and len(parts) >= 4:
                mod_raw, key_raw, desc_raw = parts[0], parts[1], parts[2]
                dispatcher = parts[3].strip()
                arg = ",".join(parts[4:]).strip() if len(parts) > 4 else ""
                description = desc_raw.strip().strip('"').strip("'")
            else:
                mod_raw, key_raw = parts[0], parts[1]
                dispatcher = parts[2].strip()
                arg = ",".join(parts[3:]).strip() if len(parts) > 3 else ""
                description = inline_comment or humanize_dispatcher(dispatcher, arg)
                if not inline_comment and mod_raw.startswith("$"):
                    description = humanize_var(mod_raw[1:])

            modmask, key = resolve_mod_key(mod_raw, key_raw, variables)
            if not key:
                continue

            full_description = format_description(current_category, description)
            if not full_description:
                continue

            fingerprint = (modmask, key, dispatcher, arg)
            descriptions[fingerprint] = full_description

    return descriptions, categories


def load_hyprctl_binds() -> list[dict[str, Any]]:
    try:
        output = subprocess.check_output(["hyprctl", "binds", "-j"], text=True)
        data = json.loads(output)
        return data if isinstance(data, list) else []
    except (subprocess.CalledProcessError, FileNotFoundError, json.JSONDecodeError):
        return []


def should_hide(bind: dict[str, Any]) -> bool:
    key = str(bind.get("key", "")).upper()
    if key in HIDDEN_KEYS:
        return True
    if bind.get("catch_all"):
        return True
    dispatcher = str(bind.get("dispatcher", ""))
    arg = str(bind.get("arg", ""))
    if dispatcher in HIDDEN_DISPATCHERS:
        return True
    if arg in HIDDEN_ARGS or arg.lower() in {x.lower() for x in HIDDEN_ARGS}:
        return True
    if dispatcher == "global" and "interrupt" in arg.lower():
        return True
    return False


def merge_binds(hypr_conf: Path) -> dict[str, Any]:
    descriptions, config_categories = parse_config_files(hypr_conf)
    binds = load_hyprctl_binds()
    merged: list[dict[str, Any]] = []
    categories: list[str] = list(config_categories)

    if binds:
        for bind in binds:
            if should_hide(bind):
                continue

            modmask = int(bind.get("modmask", 0))
            key = normalize_key(str(bind.get("key", "")))
            dispatcher = str(bind.get("dispatcher", ""))
            arg = str(bind.get("arg", ""))
            fingerprint = (modmask, key, dispatcher, arg)

            hypr_desc = str(bind.get("description", "")).strip()
            config_desc = descriptions.get(fingerprint, "")

            if bind.get("has_description") and hypr_desc:
                description = hypr_desc
            elif config_desc:
                description = config_desc
            elif hypr_desc:
                description = hypr_desc
            else:
                description = ""

            if not description:
                continue

            bind = dict(bind)
            bind["description"] = description
            bind["key"] = key
            merged.append(bind)

            category = description.split(":", 1)[0].strip() if ":" in description else ""
            if category and category not in categories:
                categories.append(category)
    else:
        for (modmask, key, dispatcher, arg), description in descriptions.items():
            bind = bind_dict(modmask, key, dispatcher, arg, description)
            if should_hide(bind):
                continue
            merged.append(bind)

    return {"keybinds": merged, "categories": categories}


def main() -> int:
    hypr_conf = Path.home() / ".config" / "hypr" / "hyprland.conf"
    if len(sys.argv) > 1:
        hypr_conf = Path(sys.argv[1]).expanduser()
    print(json.dumps(merge_binds(hypr_conf), ensure_ascii=False))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
