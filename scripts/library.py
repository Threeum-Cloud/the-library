#!/usr/bin/env python3
"""The Library's own tool. Needs only Python 3.9 or newer.

  python3 scripts/library.py check            is library.json correct?
  python3 scripts/library.py catalog          write CATALOG.md from library.json
  python3 scripts/library.py links [part/of]  does every file still answer, with the size we list? (part/of: 1/4 checks a quarter)
  python3 scripts/library.py script <model>   print the exact script that "/run/<model>" serves
"""
import json
import pathlib
import re
import sys
import time
import urllib.error
import urllib.request
from concurrent.futures import ThreadPoolExecutor
from urllib.parse import quote

ROOT = pathlib.Path(__file__).resolve().parent.parent
SITE = "https://mindyard.threeum.cloud"
VERSIONS = ["lighter", "standard", "better", "full"]
CAN = {"tools", "thinking", "pictures", "sound", "search", "decision", "voice", "creates"}
MADE_IN = {"USA", "EU", "UK", "China", "elsewhere"}
# Small files that sit next to a model but are not the model.
HELPER = re.compile(r"mmproj|imatrix|mtp|draft|dflash|dspark|eagle3", re.I)
EXTRA = re.compile(r"^(mmproj[\w.-]*\.gguf|LICENSE(\.md)?)$")
ARCHIVE = ["Uncensored", "Code that can be tricked", "Runs its maker's code", "Read the license first", "Old file types"]
REPO = re.compile(r"[\w.-]+/[\w.-]+")


def load():
    return json.loads((ROOT / "library.json").read_text(encoding="utf-8"))["models"]


def size(n):
    return f"{n / 1e9:.1f} GB" if n >= 1e9 else f"{max(1, round(n / 1e6))} MB"


def versions(model):
    return [(s["size"], v) for s in model["sizes"] for v in s["versions"]]


def problems(models):
    bad, seen, ids = [], set(), [m["id"] for m in models]
    if ids != sorted(ids):
        bad.append("models are not in order of id")
    for m in models:
        say = lambda text: bad.append(f"{m['id']}: {text}")
        if not re.fullmatch(r"[a-z0-9][a-z0-9._-]*", m["id"]):
            say("the id may use only a-z, 0-9, dot, dash and underscore")
        if m["id"] in seen:
            say("listed twice")
        seen.add(m["id"])
        for key in ("name", "maker", "about", "license"):
            if not m.get(key):
                say(f"no {key}")
        if m.get("archive") and m["archive"] not in ARCHIVE:
            say(f"unknown archive shelf {m['archive']}")
        if set(m["can"]) - CAN:
            say(f"unknown ability {sorted(set(m['can']) - CAN)}")
        if not m["sizes"] and not m.get("original"):
            say("no files")
        if m.get("archive") and not m.get("warnings"):
            say("a model in the archive needs a warning")
        if set(m.get("made_in", [])) - MADE_IN:
            say(f"unknown place {sorted(set(m['made_in']) - MADE_IN)}")
        for w in m.get("warnings", []):
            if not w.get("title") or not w.get("text"):
                say("a warning needs a title and a text")
        if m.get("original") and not REPO.fullmatch(m["original"]["repo"]):
            say("the original repo is not maker/name")
        for _, v in versions(m):
            if v["id"] in seen and v["id"] != m["id"]:
                say(f"{v['id']} is used twice")
            seen.add(v["id"])
            if v["version"] not in VERSIONS:
                say(f"unknown version {v['version']}")
            if not isinstance(v["bytes"], int) or v["bytes"] < 1_000_000:
                say(f"{v['id']} has a wrong size")
            if not REPO.fullmatch(v["repo"]):
                say(f"{v['id']}: repo is not maker/name")
            # a picture reader (mmproj) and the license may come along with a model, never alone
            main = [f for f in v["files"] if not EXTRA.search(f)]
            for f in v["files"] if main else [""]:
                if ".." in f or not (EXTRA.search(f) or f.endswith(".gguf") and not HELPER.search(f)):
                    say(f"{v['id']}: {f!r} is not a model file")
    return bad


def table(models, warn=False):
    head = ["Model", "Made by", "Made in", "What it does", "Smallest download", "Chat line", "License"] + (["Warning"] if warn else [])
    out = ["| " + " | ".join(head) + " |", "| " + " | ".join(":-:" if h == "Chat line" else "---" for h in head) + " |"]
    for m in sorted(models, key=lambda m: m["name"].lower()):
        vs = [v for _, v in versions(m)]
        small = size(min(v["bytes"] for v in vs)) if vs else f"{size(m['original']['bytes'])}, full set"
        row = [f"[{m['name']}]({SITE}/library/{m['id']}/)", m["maker"], ", ".join(p.capitalize() if p == "elsewhere" else p for p in m.get("made_in", [])), m["about"], small, "✓" if any(v["chat"] for v in vs) else "", m["license"]]
        if warn:
            titles = [w["title"].removeprefix("Warning: ") for w in m["warnings"]]
            row.append("; ".join(t[0].upper() + t[1:] for t in titles))
        out.append("| " + " | ".join(c.replace("|", "\\|") for c in row) + " |")
    return out


def catalog(models):
    archive = [m for m in models if m.get("archive")]
    care = [m for m in models if m.get("warnings") and not m.get("archive")]
    notes = {w["title"]: w["text"] for m in care for w in m["warnings"]}
    out = [
        "# Every model in The Library",
        "",
        f"{len(models)} models. This page is made from [library.json](library.json) by `scripts/library.py catalog`, so please do not edit it by hand.",
        "",
        "**Smallest download** is the lightest version we list. Models marked *full set* have only the maker's original files, for developers and servers. "
        "**Chat line** means that one line in a terminal downloads the model and starts a chat. "
        "**Made in** is where the maker has its main office. It is empty when we could not confirm it.",
        "",
        f"{len(archive)} of them are in [the archive](#the-archive): old, uncensored, or with a problem you should know about.",
        "",
        *table([m for m in models if not m.get("archive")]),
        "",
        "## Good to know first",
        "",
        "These models are not in the archive, but read the note before you use one.",
        "",
        *[f"- **{t}.** {text} *{', '.join(sorted((m['name'] for m in care if t in [w['title'] for w in m['warnings']]), key=str.lower))}*" for t, text in notes.items()],
        "",
        "## The archive",
        "",
        "A library keeps the good and the bad. Read the warning before you take one of these home. We leave out anything malicious.",
    ]
    for shelf in ARCHIVE:
        mine = [m for m in archive if m["archive"] == shelf]
        if not mine:
            continue
        out += ["", f"### {shelf}", ""]
        said = {w["title"]: w["text"] for m in mine for w in m["warnings"]}
        out += [f"- **{title}.** {text}" for title, text in said.items()]
        out += ["", *table(mine, warn=True)]
    return "\n".join(out) + "\n"


def ask(job):
    """Reads the first 4 bytes of a file. Returns (all bytes in the file, what is wrong)."""
    name, repo, file = job
    url = f"https://huggingface.co/{repo}/resolve/main/{quote(file)}"
    why = "no answer"
    for _ in range(4):
        try:
            req = urllib.request.Request(url, headers={"User-Agent": "the-library-link-check", "Range": "bytes=0-3"})
            with urllib.request.urlopen(req, timeout=30) as r:
                start, total = r.read(4), int((r.headers.get("Content-Range") or "/0").split("/")[1])
            return total, None if start == b"GGUF" or file.startswith("LICENSE") else f"{name}: {file} is not a model file"
        except urllib.error.HTTPError as x:
            why = f"HTTP {x.code}"
            if x.code not in (429, 500, 502, 503, 504):
                break
            time.sleep(20)
        except OSError as x:
            why = str(x)
            time.sleep(3)
    return 0, f"{name}: {url} {why}"


def links(models, part=1, of=1):
    todo = [v for m in models for _, v in versions(m)][part - 1 :: of]
    jobs = [(v["id"], v["repo"], f) for v in todo for f in v["files"]]
    with ThreadPoolExecutor(8) as pool:
        got = dict(zip(jobs, pool.map(ask, jobs)))
    bad = [why for _, why in got.values() if why]
    for v in todo:
        mine = [got[(v["id"], v["repo"], f)] for f in v["files"]]
        if not any(why for _, why in mine) and sum(n for n, _ in mine) != v["bytes"]:
            bad.append(f"{v['id']}: we list {v['bytes']} bytes, the source has {sum(n for n, _ in mine)}")
    print(f"{len(todo)} downloads, {len(jobs)} files, {len(bad)} wrong")
    return bad


def script(models, name):
    for m in models:
        for s, v in versions(m):
            if v["id"] == name and v["chat"]:
                title = m["name"] if s == "standard" else f"{m['name']} {s.upper()}"
                title = re.sub(r"[^\w .+-]", "", title, flags=re.A)
                return f"MODEL='{name}'\nNAME='{title}'\nBYTES={v['bytes']}\nFILES={len(v['files'])}\n" + (ROOT / "run.sh").read_text(encoding="utf-8")
    raise SystemExit(f"No chat line for {name!r}. See CATALOG.md.")


def main(args):
    what = args[0] if args else ""
    models = load()
    if what == "check":
        bad = problems(models)
        page = ROOT / "CATALOG.md"
        if not page.exists() or page.read_text(encoding="utf-8") != catalog(models):
            bad.append("CATALOG.md is out of date: run python3 scripts/library.py catalog")
        print(f"{len(models)} models, {len(bad)} problems")
    elif what == "catalog":
        (ROOT / "CATALOG.md").write_text(catalog(models), encoding="utf-8")
        return
    elif what == "links":
        bad = links(models, *map(int, args[1].split("/"))) if len(args) > 1 else links(models)
    elif what == "script" and len(args) == 2:
        print(script(models, args[1]), end="")
        return
    else:
        raise SystemExit(__doc__)
    if bad:
        raise SystemExit("\n".join(bad))


if __name__ == "__main__":
    main(sys.argv[1:])
