"""Static TweakDB model (read-only): vanilla .tweak records + every installed TweakXL yaml on top, enough to sum
a weapon's Constant Additive / Multiplier stat modifiers over its real statModifierGroups + statModifiers.
DamagePerHit = DPS * (Mag*CycleTimeBase + ReloadTimeBase + ReloadEndTimeBase) / (Mag * ProjectilesPerShotBase)."""
import glob, json, os, re, sys

G = r"C:\Program Files (x86)\Steam\steamapps\common\Cyberpunk 2077"
RED = os.path.join(G, "tools", "redmod", "tweaks")
TW = os.path.join(G, "r6", "tweaks")
STATS = ["DPS", "CycleTimeBase", "MagazineCapacityBase", "ReloadTimeBase", "ReloadEndTimeBase", "ProjectilesPerShotBase", "HeadshotDamageMultiplier"]

# ---------- vanilla .tweak ----------
short = {}     # XModifier -> stat
V = {}         # full name -> dict(parent, groups(list|None), groups_add(list), mods(list of ids/inline dicts), inline list)
def strip_comments(t):
    return re.sub(r"//[^\n]*", "", t)

def parse_block_items(body):
    """items of a [ ... ] array: either "Name" strings or {inline} : Type"""
    out = []
    i = 0
    while i < len(body):
        c = body[i]
        if c == '"':
            j = body.index('"', i + 1); out.append(("ref", body[i + 1:j])); i = j + 1
        elif c == "{":
            depth, j = 1, i + 1
            while depth:
                if body[j] == "{": depth += 1
                elif body[j] == "}": depth -= 1
                j += 1
            inner = body[i + 1:j - 1]
            m = re.match(r"\s*:\s*(\w+)", body[j:])
            typ = m.group(1) if m else "?"
            out.append(("inline", inner, typ)); i = j + (m.end() if m else 0)
        else:
            i += 1
    return out

def array_after(body, key):
    m = None
    for mm in re.finditer(r"(?:fk<\s*\w+\s*>\[\]\s*)?\b" + key + r"\s*(\+?=)\s*\[", body):
        pre = body[:mm.start()]
        if pre.count("{") == pre.count("}"):
            m = mm; break
    if not m: return None, None
    i, depth = m.end(), 1
    j = i
    while depth:
        if body[j] == "[": depth += 1
        elif body[j] == "]": depth -= 1
        j += 1
    return m.group(1), body[i:j - 1]

def inline_mod(inner, typ):
    st = re.search(r'statType\s*=\s*"BaseStats\.(\w+)"', inner)
    mt = re.search(r'modifierType\s*=\s*"(\w+)"', inner)
    v = re.search(r'\bvalue\s*=\s*([-\d.]+)f?', inner)
    stat = st.group(1) if st else short.get(typ)
    kind = "const" if ("Constant" in typ or typ in short) else typ
    return dict(stat=stat, mt=mt.group(1) if mt else "Additive", value=float(v.group(1)) if v else None, kind=kind)

files = glob.glob(os.path.join(RED, "**", "*.tweak"), recursive=True)
texts = {f: strip_comments(open(f, encoding="utf-8", errors="replace").read()) for f in files}
for f, t in texts.items():
    for m in re.finditer(r"^(\w+Modifier)\s*:\s*ConstantStatModifier\s*\{(.*?)^\}", t, re.S | re.M):
        s = re.search(r'statType\s*=\s*"BaseStats\.(\w+)"', m.group(2))
        if s: short[m.group(1)] = s.group(1)
for f, t in texts.items():
    pkg = re.search(r"^package\s+(\w+)", t, re.M)
    pkg = pkg.group(1) if pkg else ""
    for m in re.finditer(r"^(\w+)\s*:\s*(\w+)\s*\{(.*?)^\}", t, re.S | re.M):
        name, parent, body = m.group(1), m.group(2), m.group(3)
        full = (pkg + "." if pkg else "") + name
        rec = dict(parent=((pkg + "." + parent) if pkg and "." not in parent else parent), groups=None, groups_add=[], mods=None, mods_add=[])
        op, arr = array_after(body, "statModifierGroups")
        if arr is not None:
            refs = [x[1] for x in parse_block_items(arr) if x[0] == "ref"]
            if op == "+=": rec["groups_add"] = refs
            else: rec["groups"] = refs
        op, arr = array_after(body, "statModifiers")
        if arr is not None:
            items = []
            for k, x in enumerate(parse_block_items(arr)):
                if x[0] == "ref": items.append(("ref", x[1]))
                else: items.append(("inline", full + "_inline" + str(k), inline_mod(x[1], x[2])))
            if op == "+=": rec["mods_add"] = items
            else: rec["mods"] = items
        st = re.search(r'statType\s*=\s*"BaseStats\.(\w+)"', body)
        if st:
            mt = re.search(r'modifierType\s*=\s*"(\w+)"', body); v = re.search(r'\bvalue\s*=\s*([-\d.]+)f?', body)
            rec["self_mod"] = dict(stat=st.group(1), mt=mt.group(1) if mt else "Additive", value=float(v.group(1)) if v else None, kind="const" if "Constant" in parent else parent)
        V[full] = rec

# inline ids in vanilla groups are numbered per record by position among inline items only
for full, rec in V.items():
    if rec.get("mods"):
        k, new = 0, []
        for it in rec["mods"]:
            if it[0] == "inline":
                new.append(("inline", full + "_inline" + str(k), it[2])); k += 1
            else:
                new.append(it)
        rec["mods"] = new

INL = {}
for full, rec in V.items():
    for it in (rec.get("mods") or []) + (rec.get("mods_add") or []):
        if it[0] == "inline": INL[it[1]] = it[2]

# ---------- TweakXL yaml on top ----------
TOP = re.compile(r"^\ufeff?([A-Za-z0-9_]+\.[A-Za-z0-9_.&]+):\s*(.*)$")
Y = {}   # name -> list of (file, lines) in load order
def _not_author(f):
    # LF_NO_HC22 = the weapon authors' view: the vanilla base without the mods that re-tune every vanilla gun -
    # HARDCORE22 (main profile) and Gunsensical (Combat Evolved test profile, r6\tweaks\Gunsensical\...)
    if not os.environ.get("LF_NO_HC22"):
        return False
    if os.path.basename(f).upper().startswith('HARDCORE22'):
        return True
    rel = os.path.relpath(f, TW).replace("\\", "/").lower()
    return rel.split("/")[0] == "gunsensical"
yfiles = [f for f in sorted(glob.glob(os.path.join(TW, "**", "*.yaml"), recursive=True) + glob.glob(os.path.join(TW, "**", "*.yml"), recursive=True), key=lambda p: p.lower()) if not _not_author(f)]
for f in yfiles:
    text = open(f, encoding="utf-8-sig", errors="replace").read()
    name, body = None, []
    for line in text.splitlines():
        m = TOP.match(line)
        if m and line[0] not in " \t":
            if name: Y.setdefault(name, []).append((f, body))
            name, body = m.group(1), []
            rest = m.group(2).strip()
            if rest.startswith("{") and rest.rstrip().endswith("}"):
                for kv in rest.strip("{} ").split(","):
                    if ":" in kv:
                        k, v = kv.split(":", 1); body.append("  " + k.strip() + ": " + v.strip())
        elif name is not None:
            if line.strip() and line[0] not in " \t#":
                Y.setdefault(name, []).append((f, body)); name, body = None, []
            else:
                body.append(line)
    if name: Y.setdefault(name, []).append((f, body))

def yfield(body, key):
    for l in body:
        s = l.strip()
        if s.startswith(key + ":") and (len(l) - len(l.lstrip())) <= 4:
            return s.split(":", 1)[1].strip().strip('"\'')
    return None

def ylist(body, key):
    """-> (mode, items) mode: replace/append ; items: refs or inline dicts"""
    lines, on, ind = [], False, None
    for l in body:
        s = l.strip()
        if not s or s.startswith("#"): continue
        lead = len(l) - len(l.lstrip())
        if not on and s.startswith(key + ":") and lead <= 4:
            on, ind = True, lead
            rest = s.split(":", 1)[1].strip()
            if rest.startswith("["):
                return "replace", [("ref", x.strip().strip('"\'')) for x in rest.strip("[]").split(",") if x.strip()]
            continue
        if on:
            if lead <= ind and not (s.startswith("-") and lead == ind):
                break
            lines.append((lead, s))
    if not on: return None, []
    items, cur, mode, item_ind = [], None, "replace", None
    for lead, s in lines:
        if s.startswith("- ") or s == "-":
            if item_ind is None: item_ind = lead
            if lead == item_ind:
                if cur: items.append(("inline", cur)); cur = None
                v = s[1:].strip()
                tag = re.match(r"^!(append-once|append|prepend-once|prepend|remove)\b\s*", v)
                if tag:
                    mode = "append" if "remove" not in tag.group(1) else "remove"; v = v[tag.end():].strip()
                if not v: cur = {}
                elif ":" in v and not re.match(r"^[A-Za-z0-9_]+\.[A-Za-z0-9_.]+$", v):
                    k, vv = v.split(":", 1); cur = {k.strip(): vv.strip()}
                else:
                    items.append(("ref", v.split("#")[0].strip()))
                continue
        if cur is not None and ":" in s:
            k, vv = s.split(":", 1); cur[k.strip()] = vv.strip()
    if cur: items.append(("inline", cur))
    return mode, items

def ymod(d):
    st = d.get("statType", ""); st = st.split(".")[-1] if st else None
    try: v = float(d.get("value")) if d.get("value") not in (None, "") else None
    except ValueError: v = None
    typ = d.get("$type", "gamedataConstantStatModifier_Record")
    return dict(stat=st, mt=d.get("modifierType", "Additive"), value=v, kind="const" if "Constant" in typ else typ)

# ---------- resolution ----------
def rec_y(name):
    return Y.get(name, [])

def base_of(name):
    for f, body in rec_y(name):
        b = yfield(body, "$base")
        if b: return b
    return None

def groups_of(name, depth=0):
    if depth > 20: return []
    gl = None
    yb = base_of(name)
    if yb:
        gl = list(groups_of(yb, depth + 1))
    elif name in V:
        r = V[name]
        if r["groups"] is not None: gl = list(r["groups"])
        else: gl = list(groups_of(r["parent"], depth + 1)) if r["parent"] in V or base_of(r["parent"]) else []
        gl += r["groups_add"]
    else:
        gl = []
    for f, body in rec_y(name):
        mode, items = ylist(body, "statModifierGroups")
        refs = [x[1] for x in items if x[0] == "ref"]
        if mode == "replace": gl = refs
        elif mode == "append": gl += [x for x in refs if x not in gl]
        elif mode == "remove": gl = [x for x in gl if x not in refs]
    return gl

def mods_of(name, depth=0):
    """list of modifier ids / inline dicts of a record (group or item)"""
    if depth > 20: return []
    ml = []
    yb = base_of(name)
    if yb:
        ml = list(mods_of(yb, depth + 1))
    elif name in V:
        r = V[name]
        if r["mods"] is not None: ml = list(r["mods"])
        elif r["parent"] in V: ml = list(mods_of(r["parent"], depth + 1))
        ml += r["mods_add"]
    for f, body in rec_y(name):
        mode, items = ylist(body, "statModifiers")
        new = [("ref", x[1]) if x[0] == "ref" else ("yinline", ymod(x[1])) for x in items]
        if mode == "replace": ml = new
        elif mode == "append": ml += new
        elif mode == "remove":
            rm = {x[1] for x in new if x[0] == "ref"}; ml = [x for x in ml if not (x[0] in ("ref", "inline") and x[1] in rm)]
    return ml

def mod_value(item, depth=0):
    """-> dict(stat, mt, value, kind) for a modifier entry, with yaml overrides of the record applied"""
    if item[0] == "yinline": return item[1]
    rid = item[1]
    d = None
    if item[0] == "inline": d = dict(item[2])
    elif rid in V and V[rid].get("self_mod"): d = dict(V[rid]["self_mod"])
    elif rid in INL: d = dict(INL[rid])
    yb = base_of(rid)
    if yb and d is None: d = mod_value(("ref", yb), depth + 1) if depth < 10 else None
    for f, body in rec_y(rid):
        st = yfield(body, "statType"); mt = yfield(body, "modifierType"); v = yfield(body, "value"); ty = yfield(body, "$type")
        if d is None: d = dict(stat=None, mt="Additive", value=None, kind="const")
        if st: d["stat"] = st.split(".")[-1]
        if mt: d["mt"] = mt
        if v is not None:
            try: d["value"] = float(v)
            except ValueError: pass
        if ty: d["kind"] = "const" if "Constant" in ty else ty
    return d

def stats_of(name):
    add = {s: 0.0 for s in STATS}; mul = {s: 1.0 for s in STATS}; src = []
    entries = []
    for g in groups_of(name):
        for it in mods_of(g): entries.append((g, it))
    for it in mods_of(name): entries.append((name, it))
    for g, it in entries:
        d = mod_value(it)
        if not d or d.get("stat") not in add or d.get("value") is None or d.get("kind") != "const": continue
        if d["mt"] == "Additive": add[d["stat"]] += d["value"]
        elif d["mt"] == "Multiplier": mul[d["stat"]] *= d["value"]
        src.append((g, d["stat"], d["mt"], d["value"]))
    out = {s: add[s] * mul[s] for s in STATS}
    return out, src

def dph(s):
    mag = max(s["MagazineCapacityBase"], 1); proj = max(s["ProjectilesPerShotBase"], 1)
    cyc = max(s["CycleTimeBase"], 0.01)
    return s["DPS"] * (mag * cyc + s["ReloadTimeBase"] + s["ReloadEndTimeBase"]) / (mag * proj)

if __name__ == "__main__":
    for n in sys.argv[1:]:
        s, src = stats_of(n)
        print(n, "groups:", groups_of(n))
        for x in src: print("   ", x)
        print("  =>", {k: round(v, 3) for k, v in s.items()}, "DPH", round(dph(s), 1))
