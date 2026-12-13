#!/usr/bin/env python3
"""Build Data/*.lua from the research.

    python3 tools/build_data.py           # write Data/*.lua
    python3 tools/build_data.py --check   # fail if Data/*.lua is stale or the data breaks a rule

Inputs:
    research/parts/druid.json   facts from the research (every fact cites its sources)
    research/parts/addon.json   the addon's own text: what's new, form tips, assumptions,
                                curated corrections on top of druid.json

Rules checked (both modes):
    * every spell, form, quest, reagent and spec cites at least one source URL
    * no invented numbers: a rank without a level is kept as a gap, never filled
    * player-facing text has no em dashes and no emoji (house style)
"""
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PARTS = os.path.join(ROOT, "research", "parts")
OUT = os.path.join(ROOT, "Data")

EMOJI = re.compile("[\U0001F300-\U0001FAFF\u2600-\u27BF]")


def load(name):
    with open(os.path.join(PARTS, name), encoding="utf-8") as f:
        return json.load(f)


def lua(v, indent=0):
    pad = "    " * indent
    if v is None:
        return "nil"
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, (int, float)):
        return repr(v)
    if isinstance(v, str):
        s = v.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n")
        return '"' + s + '"'
    if isinstance(v, list):
        if not v:
            return "{}"
        inner = ",\n".join(pad + "    " + lua(x, indent + 1) for x in v)
        return "{\n" + inner + ",\n" + pad + "}"
    if isinstance(v, dict):
        items = [(k, x) for k, x in v.items() if x is not None]
        if not items:
            return "{}"
        parts = []
        for k, x in items:
            key = k if re.match(r"^[A-Za-z_][A-Za-z0-9_]*$", k) and k not in ("for", "end", "and", "or", "not", "nil", "true", "false", "function", "local", "if", "then", "else", "while", "do", "repeat", "until", "return", "break", "in", "elseif") else "[" + lua(k) + "]"
            parts.append(pad + "    " + key + " = " + lua(x, indent + 1))
        return "{\n" + ",\n".join(parts) + ",\n" + pad + "}"
    raise TypeError(type(v))


errors = []


def need_source(rec, what):
    if not rec.get("sources"):
        errors.append(f"{what}: no source")


def cite(rec, checked):
    """sources[] -> source_url (first) + sources (all) + checked."""
    src = [s for s in (rec.get("sources") or []) if s]
    out = dict(rec)
    out["source_url"] = src[0] if src else None
    out["sources"] = src
    out["checked"] = rec.get("checked") or checked
    return out


def text_rules(obj, path="data"):
    if isinstance(obj, str):
        if "\u2014" in obj:
            errors.append(f"{path}: em dash in text: {obj[:60]!r}")
        if EMOJI.search(obj):
            errors.append(f"{path}: emoji in text: {obj[:60]!r}")
    elif isinstance(obj, list):
        for i, x in enumerate(obj):
            text_rules(x, f"{path}[{i}]")
    elif isinstance(obj, dict):
        for k, x in obj.items():
            if k not in ("sources", "source_url"):
                text_rules(x, f"{path}.{k}")


def build():
    d = load("druid.json")
    a = load("addon.json")
    meta = d.get("meta", {})
    checked = meta.get("checked")
    over = a.get("overrides", {})

    def apply(kind, rec):
        o = over.get(kind, {}).get(rec.get("key")) or over.get(kind, {}).get(rec.get("name"))
        if o:
            rec = dict(rec)
            rec.update(o)
        return rec

    forms = []
    for f in d.get("forms", []):
        f = apply("forms", f)
        need_source(f, "form " + f.get("name", "?"))
        forms.append(cite(f, checked))
    quest_or_talent_forms = {f["spell"] for f in forms if f.get("how") in ("quest", "talent") and f.get("spell")}

    spells = []
    for s in d.get("spells", []):
        s = apply("spells", s)
        need_source(s, "spell " + s.get("name", "?"))
        rec = cite(s, checked)
        # Rank 1 from a quest, a book or a talent: the trainer only teaches later ranks.
        if s.get("how") in ("quest", "talent", "book") or s.get("name") in quest_or_talent_forms:
            rec["trainer_from_rank"] = 2
        if s.get("how") == "removed":
            rec["trainer"] = False
        ranks = []
        for r in s.get("ranks") or []:
            ranks.append({"rank": r.get("rank"), "level": r.get("level"), "id": r.get("id")})
        rec["ranks"] = ranks
        spells.append(rec)

    reagents = []
    for r in d.get("reagents", []):
        r = apply("reagents", r)
        need_source(r, "reagent " + r.get("item", "?"))
        reagents.append(cite(r, checked))

    quests = []
    for q in d.get("quests", []) + a.get("extra_quests", []):
        q = apply("quests", q)
        need_source(q, "quest " + q.get("name", "?"))
        rec = cite(q, checked)
        ids = list(q.get("ids") or [])
        if q.get("id") and q["id"] not in ids:
            ids.insert(0, q["id"])
        rec["ids"] = ids
        if not rec.get("key"):
            rec["key"] = re.sub(r"[^a-z0-9]+", "_", q.get("name", "").lower()).strip("_")
        quests.append(rec)

    specs = []
    for s in d.get("specs", []):
        s = apply("specs", s)
        need_source(s, "spec " + s.get("name", "?"))
        specs.append(cite(s, checked))

    conflicts = []
    for c in d.get("conflicts", []) + a.get("conflicts", []):
        detail = c.get("detail") or " vs ".join(x for x in (c.get("a"), c.get("b")) if x)
        conflicts.append({"topic": c.get("what") or c.get("topic"), "detail": detail, "sources": c.get("sources") or []})
    gaps = [{"gap": g if isinstance(g, str) else g.get("gap")} for g in d.get("gaps", []) + a.get("gaps", [])]

    data_meta = {
        "checked": checked, "client": meta.get("client", "1.60.1"), "toc_interface": meta.get("interface", 16001),
        "class": "Druid", "max_level": 60,
    }
    files = {
        "Meta.lua": [("Meta", data_meta)],
        "Spells.lua": [("Spells", spells), ("Forms", forms), ("Reagents", reagents)],
        "Druid.lua": [("Specs", specs), ("Quests", quests), ("Trainers", [cite(t, checked) for t in d.get("trainers", [])]),
                      ("FormTips", [cite(t, checked) for t in a.get("form_tips", [])]),
                      ("Moonglade", cite(a["moonglade"], checked) if a.get("moonglade") else None),
                      ("Hotfixes", [cite(h, checked) for h in d.get("hotfixes", [])]),
                      ("Changes", a.get("changes", []))],
        "Notes.lua": [("Conflicts", conflicts), ("Gaps", gaps), ("Assumptions", a.get("assumptions", []))],
    }
    for t in a.get("form_tips", []):
        need_source(t, "form tip")
    if a.get("moonglade"):
        need_source(a["moonglade"], "moonglade")
    text_rules({k: v for name, entries in files.items() for k, v in entries})

    out = {}
    for name, entries in files.items():
        body = ["-- GENERATED by tools/build_data.py from research/parts/*.json. Do not edit by hand.",
                "local _, ns = ...", "ns.Data = ns.Data or {}"]
        for key, val in entries:
            body.append(f"ns.Data.{key} = {lua(val)}")
        out[name] = "\n".join(body) + "\n"
    return out


def main():
    check = "--check" in sys.argv
    out = build()
    if errors:
        for e in errors:
            print("ERROR:", e)
        sys.exit(1)
    stale = []
    for name, text in out.items():
        path = os.path.join(OUT, name)
        old = open(path, encoding="utf-8").read() if os.path.exists(path) else None
        if old != text:
            stale.append(name)
            if not check:
                os.makedirs(OUT, exist_ok=True)
                with open(path, "w", encoding="utf-8") as f:
                    f.write(text)
    if check:
        if stale:
            print("STALE:", ", ".join(stale), "(run python3 tools/build_data.py)")
            sys.exit(1)
        print("Data/*.lua up to date; data rules pass.")
    else:
        print("wrote" if stale else "unchanged", ", ".join(stale) or "")


if __name__ == "__main__":
    main()
