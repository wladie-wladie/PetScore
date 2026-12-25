#!/usr/bin/env python3
"""Rebuilds Data.lua from the two MIT-licensed sources and reports what changed.

  python tools/update_data.py                 fetch, check, write, report
  python tools/update_data.py --release       also raise the version and the changelog
  python tools/update_data.py --observations export.txt [...]   add /petscore export texts

Stops without writing anything if a source is no longer MIT, looks broken,
or shrinks: a bad upstream day must not reach players.
"""
import argparse, datetime, pathlib, re, subprocess, sys, tempfile
import lupa.lua51 as lupa

ROOT = pathlib.Path(__file__).resolve().parent.parent
SOURCES = {
    "tsl": ("https://github.com/chazlander/TrueshotLodge.git", ["data/Families.lua", "data/Abilities.lua", "data/NPCs.lua"]),
    "fhp": ("https://github.com/Jazzman1976/Forever-Hunter-Pets.git", ["Data/Data.lua"]),
}
MAX_LOSS = 0.03        # share of beasts that may disappear in one update
MAX_CHANGED = 0.25     # share of beasts that may change speed or family


class Stop(Exception):
    pass


def vals(t):
    return list(t.values()) if t else []


def load_lua(text, name, ns, runtime):
    # Other people's files: run with an empty environment and a step limit, so
    # they can only fill the table they are given.
    run = runtime.eval("""function(src, name, ns)
        local f = assert(loadstring(src, name))
        setfenv(f, {})
        debug.sethook(function() error("source file runs too long") end, "", 5e7)
        local ok, err = pcall(f, "x", ns)
        debug.sethook()
        assert(ok, err)
    end""")
    if text.startswith("\x1b"):
        raise Stop(f"{name}: bytecode instead of source")
    run(text, name, ns)


ALPHABET = {c: i for i, c in enumerate("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/")}


def unpack(text):
    """TrueshotLodge packs a point (percent of the map, steps of 0.2) into three characters."""
    out = []
    for i in range(0, len(text) - 2, 3):
        n = ALPHABET[text[i]] * 4096 + ALPHABET[text[i + 1]] * 64 + ALPHABET[text[i + 2]]
        out.append((n // 501 * 2, n % 501 * 2))
    return out


def places(points, radius=60, limit=8):
    """The few places that matter, busiest first: real spawn points at the heart of each cluster."""
    left, out = sorted(set(points)), []
    near = lambda a, b: (a[0] - b[0]) ** 2 + (a[1] - b[1]) ** 2 <= radius ** 2
    while left and len(out) < limit:
        heart = max(left, key=lambda p: (sum(near(p, q) for q in left), p))
        out.append(heart)
        left = [q for q in left if not near(heart, q)]
    return "".join(f"{min(x, 999):03d}{min(y, 999):03d}" for x, y in out)


def fetch(where):
    commits = {}
    for key, (url, files) in SOURCES.items():
        target = where / key
        subprocess.run(["git", "clone", "-q", "--depth", "1", url, str(target)], check=True)
        lic = next(iter(sorted(target.glob("LICENSE*"))), None)
        if not lic or "MIT License" not in lic.read_text("utf-8")[:200]:
            raise Stop(f"{key}: the license is no longer MIT, check it by hand")
        commits[key] = subprocess.run(["git", "-C", str(target), "log", "-1", "--format=%h %cs"], check=True, capture_output=True, text=True).stdout.strip()
    return commits


def build(where, observations):
    rt = lupa.LuaRuntime(unpack_returned_tuples=True, register_eval=False, register_builtins=False)
    ns = rt.table()
    for key, (_, files) in SOURCES.items():
        for f in files:
            load_lua((where / key / f).read_text("utf-8"), f, ns, rt)
    fam = {k: int(v.id) for k, v in ns.TameableFamilies.items()}
    ranks, users, teach = {}, {}, {}
    for key in sorted(ns.TameableAbilities):
        a = ns.TameableAbilities[key]
        if a.trainer:
            continue
        for r in vals(a.ranks):
            ranks[int(r.spell_id)] = (key, int(r.rank), int(r.pet_level), int(r.learn_id or 0))
            for n in vals(r.npc_ids):
                teach.setdefault(int(n), set()).add(int(r.spell_id))
        if vals(a.learned_by):
            users[key] = sorted(fam[x] for x in vals(a.learned_by))
    trait = {}
    for a in vals(ns.Data.abilities):
        if a.kind == "trait":
            for t in vals(a.teach):
                trait[int(t[1])] = a.speed
    cls = {None: 0, "Elite": 1, "Rare": 2, "Rare Elite": 3}
    beasts, spots = {}, {}
    for n in ns.TameableNPCs:
        b = ns.TameableNPCs[n]
        n = int(n)
        speed = trait.get(n) or b.speed
        beasts[n] = dict(name=str(b.name), family=fam[b.family], min=b.min, max=b.max or b.min, speed=speed,
                         cls=cls.get(b["class"], 1), maps=sorted(int(m) for m in b.maps.keys()) if b.maps else [],
                         ranks=sorted(teach.get(n, ())), sure=bool(n in trait or b.speed_tamed or not speed))
        for m in (b.maps.keys() if b.maps else ()):
            spots.setdefault(n, {})[int(m)] = places(unpack(b.maps[m]))
        other = ns.Data.coords[n]
        for m in (other.keys() if other else ()):
            if int(m) < 1000000 and int(m) not in spots.get(n, {}):
                t = other[m]
                spots.setdefault(n, {})[int(m)] = places([(int(t[i:i + 3]), int(t[i + 3:i + 6])) for i in range(0, len(t) - 5, 6)])
        beasts[n]["maps"] = sorted(set(beasts[n]["maps"]) | set(spots.get(n, {})))
    blocked = {}
    for n, v in ns.Data.notTameable.items():
        maps = True if v is True else sorted({int(m) for c in vals(v) if c.maps for m in c.maps.keys()})
        if maps:
            blocked[int(n)] = maps
    for o in observations:
        n = o["id"]
        b = beasts.get(n)
        if not b:
            # The export has the name in the player's language, so a new beast is marked for review.
            b = beasts[n] = dict(name=o["name"], family=o["family"], min=o["min"], max=o["max"], speed=o["speed"], cls=o["cls"], maps=o["maps"], ranks=[], sure=o["tamed"])
        if o["tamed"]:
            b["speed"], b["sure"] = o["speed"], True
            b["ranks"] = sorted(set(b["ranks"]) | (set(o["ranks"]) & set(ranks)))
        b["maps"] = b["maps"] or o["maps"]
    return dict(ranks=ranks, users=users, beasts=beasts, blocked=blocked, spots=spots)


def read_observations(paths):
    out = []
    num = lambda x, t=int: t(x) if x else None
    for p in paths:
        for line in pathlib.Path(p).read_text("utf-8").splitlines():
            f = line.strip().split(";")
            if len(f) != 10:
                continue
            out.append(dict(id=int(f[0]), family=num(f[1]), min=num(f[2]), max=num(f[3]), speed=num(f[4], float), cls=int(f[5]),
                            tamed=f[6] == "1", maps=[int(x) for x in f[7].split(",") if x], ranks=[int(x) for x in f[8].split(",") if x], name=f[9]))
    return out


def read_current():
    text = (ROOT / "Data.lua").read_text("utf-8")
    beasts, ranks = {}, {}
    for m in re.finditer(r'^  \[(\d+)\] = \{ "(.*)", (\d+), (\S+), (\S+), (\S+), (\d), \{(.*?)\}, \{(.*?)\}', text, re.M):
        beasts[int(m[1])] = dict(name=m[2], family=int(m[3]), speed=None if m[6] == "nil" else float(m[6]),
                                 ranks=[int(x) for x in re.findall(r"\d+", m[9])])
    for m in re.finditer(r'^  \[(\d+)\] = \{ "([a-z-]+)", (\d+), (\d+), (\d+) \},', text, re.M):
        ranks[int(m[1])] = (m[2], *map(int, m.groups()[2:]))
    return beasts, ranks


def check(new, old_beasts):
    known = {int(x) for x in re.findall(r"^    \[(\d+)\]\s*=\s*\{\s*-?\d+,", (ROOT / "Score.lua").read_text("utf-8"), re.M)}
    families = {b["family"] for b in new["beasts"].values()}
    if families - known:
        raise Stop(f"new pet family {sorted(families - known)}: add it to Score.lua and Locale.lua first")
    if len(new["beasts"]) < 500 or len(new["ranks"]) < 60:
        raise Stop("the sources look incomplete")
    for n, b in new["beasts"].items():
        if b["speed"] is not None and not 0.9 <= b["speed"] <= 3.5:
            raise Stop(f"{n} {b['name']}: impossible attack speed {b['speed']}")
        if b["min"] is not None and not 1 <= b["min"] <= b["max"] <= 70:
            raise Stop(f"{n} {b['name']}: impossible level")
        if re.search(r'["\\\n|]', b["name"]):
            raise Stop(f"{n}: unexpected characters in the name")
    if old_beasts:
        lost = [n for n in old_beasts if n not in new["beasts"]]
        moved = [n for n, o in old_beasts.items() if n in new["beasts"] and (o["speed"], o["family"]) != (new["beasts"][n]["speed"], new["beasts"][n]["family"])]
        if len(lost) > MAX_LOSS * len(old_beasts):
            raise Stop(f"{len(lost)} beasts would disappear")
        if len(moved) > MAX_CHANGED * len(old_beasts):
            raise Stop(f"{len(moved)} beasts would change speed or family")


def render(d, date):
    num = lambda x: "nil" if x is None else f"{x:g}"
    ids = lambda xs: "{ " + ", ".join(map(str, xs)) + " }"
    sets = lambda xs: "{ " + ", ".join(f"[{x}] = true" for x in xs) + " }"
    out = ["-- Generated by tools/update_data.py. Do not edit by hand.",
           "-- Beast, ability and attack speed data from TrueshotLodge (c) 2026 chazlander",
           "-- and Forever Hunter Pets (c) 2026 Elmar Hoefinghoff, both MIT. See LICENSES.txt.",
           "local _, ns = ...", "", f'ns.DATA_DATE = "{date}"', "",
           "-- [spellID] = { ability key, rank, pet level, hunter spell ID }", "ns.ranks = {"]
    out += ['  [%d] = { "%s", %d, %d, %d },' % (k, *v) for k, v in sorted(d["ranks"].items(), key=lambda x: (x[1][0], x[1][1]))]
    out += ["}", "", "-- Families that can use an ability. No entry: every family.", "ns.users = {"]
    out += [f'  ["{k}"] = {sets(v)},' for k, v in sorted(d["users"].items())]
    out += ["}", "", "-- [npcID] = { English name, family ID, min level, max level, attack speed, class, maps, taught ranks, true if the speed is not confirmed on a tamed pet }", "ns.beasts = {"]
    for n, b in sorted(d["beasts"].items()):
        out.append(f'  [{n}] = {{ "{b["name"]}", {b["family"]}, {num(b["min"])}, {num(b["max"])}, {num(b["speed"])}, {b["cls"]}, {ids(b["maps"])}, {ids(b["ranks"])}{"" if b["sure"] else ", true"} }},')
    out += ["}", "", "-- true: never tameable; table: not tameable on these maps.", "ns.blocked = {"]
    out += [f"  [{n}] = true," if v is True else f"  [{n}] = {sets(v)}," for n, v in sorted(d["blocked"].items())]
    out += ["}", "", "-- [npcID] = { [map] = places as xxxyyy, thousandths of the map, busiest first }", "ns.spots = {"]
    out += [f"  [{n}] = {{ " + ", ".join(f'[{m}] = "{t}"' for m, t in sorted(v.items()) if t) + " }," for n, v in sorted(d["spots"].items()) if n in d["beasts"] and any(v.values())]
    return "\n".join(out + ["}"]) + "\n"


def report(new, old_beasts, old_ranks, commits):
    nb, lines = new["beasts"], []
    label = lambda s: "{} {}".format(*new["ranks"][s][:2]) if s in new["ranks"] else str(s)
    added = [n for n in nb if n not in old_beasts]
    lost = [n for n in old_beasts if n not in nb]
    speed = [n for n in nb if n in old_beasts and nb[n]["speed"] != old_beasts[n]["speed"]]
    ranks = [n for n in nb if n in old_beasts and nb[n]["ranks"] != old_beasts[n]["ranks"]]
    abilities = [s for s in new["ranks"] if s not in old_ranks]
    def block(title, items, fmt):
        if items:
            lines.append(f"### {title}: {len(items)}")
            lines.extend("- " + fmt(i) for i in items[:60])
            if len(items) > 60:
                lines.append(f"- and {len(items) - 60} more")
            lines.append("")
    block("New beasts", added, lambda n: f"{nb[n]['name']} ({n})")
    block("Removed beasts", lost, lambda n: f"{old_beasts[n]['name']} ({n})")
    block("Attack speed changed", speed, lambda n: f"{nb[n]['name']} ({n}): {old_beasts[n]['speed']} -> {nb[n]['speed']}")
    block("Taught abilities changed", ranks, lambda n: f"{nb[n]['name']} ({n}): " + ", ".join(
        ["+" + label(s) for s in nb[n]["ranks"] if s not in old_beasts[n]["ranks"]] + ["-" + label(s) for s in old_beasts[n]["ranks"] if s not in nb[n]["ranks"]]))
    block("New ability ranks", abilities, label)
    lines.append("Sources: TrueshotLodge " + commits["tsl"] + ", Forever Hunter Pets " + commits["fhp"])
    summary = f"{len(added)} new beasts, {len(speed)} speed and {len(ranks)} ability corrections"
    return "\n".join(lines) + "\n", summary


def bump(summary, date):
    toc, core, log = ROOT / "PetScore.toc", ROOT / "Core.lua", ROOT / "CHANGELOG.md"
    old = re.search(r"## Version: (\d+)\.(\d+)\.(\d+)", toc.read_text("utf-8"))
    was, now = ".".join(old.groups()), f"{old[1]}.{old[2]}.{int(old[3]) + 1}"
    toc.write_text(toc.read_text("utf-8").replace(f"## Version: {was}", f"## Version: {now}"), "utf-8", newline="\n")
    core.write_text(core.read_text("utf-8").replace(f'ns.VERSION = "{was}"', f'ns.VERSION = "{now}"'), "utf-8", newline="\n")
    log.write_text(log.read_text("utf-8").replace("# Changelog\n", f"# Changelog\n\n## {now} ({date})\n\n- Pet data updated: {summary}.\n", 1), "utf-8", newline="\n")
    return now


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--release", action="store_true")
    p.add_argument("--observations", nargs="*", default=[])
    p.add_argument("--report", default="data-report.md")
    a = p.parse_args()
    date = datetime.date.today().isoformat()
    try:
        with tempfile.TemporaryDirectory() as tmp:
            commits = fetch(pathlib.Path(tmp))
            new = build(pathlib.Path(tmp), read_observations(a.observations))
        old_beasts, old_ranks = read_current()
        check(new, old_beasts)
    except Stop as e:
        sys.exit(f"STOPPED, nothing was changed: {e}")
    strip = lambda t: re.sub(r"ns\.DATA_DATE = .*\n", "", t)
    text = render(new, date)
    if strip(text) == strip((ROOT / "Data.lua").read_text("utf-8")):
        print("No changes.")
        return
    body, summary = report(new, old_beasts, old_ranks, commits)
    (ROOT / "Data.lua").write_text(text, "utf-8", newline="\n")
    (ROOT / a.report).write_text(body, "utf-8", newline="\n")
    print(summary + (f"; version {bump(summary, date)}" if a.release else ""))


if __name__ == "__main__":
    main()
