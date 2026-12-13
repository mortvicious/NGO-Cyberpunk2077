r"""NGO - Night Vision: build the screen effects and pack NGO_NightVision.archive (2026-12-13).

Our own worldEffect files, written from scratch as WolvenKit JSON and converted to game files. The game's own effects
are used only as *templates for the field layout* of each track item (which fields a ColorGradeV2 item has, and how
WolvenKit writes them): p_sunglasses (ExposureScale, ColorGradeV2), ep1 p_floaters (Bloom, ChromaticAberration) and
p_stealth_mode (Vignette, LoopMarker). Every value in our files is set here; nothing of Preem Night Vision or Kiroshi
Optics Night Vision is read or used.

  base\ngo\night_vision\nv_reaper.effect      night vision colour, Reaper palette (bone highlights, crimson shadows)
  base\ngo\night_vision\nv_nightcity.effect   night vision colour, Night City palette (cyan highlights, red shadows)
  base\ngo\night_vision\nv_thermal.effect     thermal (no colour, hard contrast, a dark world, hot things glow)
  base\ngo\night_vision\nv_gain_0..9.effect   night vision amplification steps (exposure + bloom), floor .. ceiling
  base\ngo\night_vision\nv_fusion / nv_chrome / nv_net / nv_echo / nv_deepscan.effect   the later modes' looks
  base\ngo\night_vision\nv_switch.effect      the switch glitch (lens fringe burst, exposure flicker, vignette pulse)
  base\ngo\night_vision\nv_drain.effect       the charge ran out (a harder 0.9 s collapse)
  base\ngo\night_vision\nv_refuse.effect      refused while the charge is low (a 0.2 s stutter)

Night vision = one colour file + one gain step running together. The adaptive gain moves between steps: the next step
starts (fades in over 0.15 s) while the old one is released (fades out over 0.15 s). The steps' values are rewritten
from the settings in the Resource/Load callback (Look.reds), so the ten steps always span floor .. ceiling.

Colour / thermal files (1.4 s): 0-0.35 rise (with a short overshoot and a fringe burst), 0.35-1.05 the loop (held while
running), 1.05-1.4 release (BreakEffectLoopEvent). Gain steps (0.6 s): 0-0.15 rise, 0.15-0.45 loop, 0.45-0.6 release.
Curve shapes the script rewrites (NGONVLook.Hold - keep the two in step):
  5 points: neutral, overshoot, hold, hold, neutral (colour / thermal files)
  6 points: 0, burst, hold, hold, burst, 0 (the lens fringe)
  4 points: neutral, hold, hold, neutral (gain steps)
No film grain and no scan lines here: the Lua overlay draws them (CONTRACT.md, Requests).

usage: python -I dev_tools\make_night_vision_effects.py
Work files: Night Vision - design\effect\ (vanilla\ templates, src\ our JSON, build\ the pack folder, check\ read-back).
"""
import copy
import hashlib
import json
import os
import shutil
import subprocess
import sys

TOOLS = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, TOOLS)
from ngo_paths import ROOT, module  # noqa: E402

WK = r"C:\Users\user\Mods\Crosstalk\tools\ext\wolvenkit\WolvenKit.CLI.exe"
GAME = r"C:\Program Files (x86)\Steam\steamapps\common\Cyberpunk 2077"
WORK = os.path.join(ROOT, "Night Vision - design", "effect")
VANILLA = os.path.join(WORK, "vanilla")
SRC = os.path.join(WORK, "src")
BUILD = os.path.join(WORK, "build")
CHECK = os.path.join(WORK, "check")
NAME = "NGO_NightVision"
REL = os.path.join("base", "ngo", "night_vision")
OUT = os.path.join(module("NGO - Night Vision"), "archive", "pc", "mod")

# the game files used as field-layout templates: (archive, path inside)
TEMPLATES = [
    (r"archive\pc\content\memoryresident_1_general.archive", r"base\fx\player\p_sunglasses\p_sunglasses.effect"),
    (r"archive\pc\ep1\ep1_2_gamedata.archive", r"ep1\fx\player\p_floaters.effect"),
    (r"archive\pc\content\memoryresident_1_general.archive", r"base\fx\player\p_stealth_mode\p_stealth_mode.effect"),
]

# colour / thermal timeline
C_LEN = 1.4
C_LOOP = (0.35, 1.05)
T5 = [0.0, 0.09, 0.25, 0.75, 1.0]
T6 = [0.0, 0.05, 0.25, 0.75, 0.85, 1.0]
FLARE = 1.35
# gain steps
G_LEN = 0.6
G_LOOP = (0.15, 0.45)
T4 = [0.0, 0.25, 0.75, 1.0]
STEPS = 10
# the switch glitch
S_LEN = 0.32

# hold values per colour file. Vectors are (R, G, B). Saturation / contrast / shadow / midtone / highlight are offsets
# (0 = unchanged, as in the game's own effects); gain and gamma multiply (1 = unchanged).
# Night files carry no exposure / bloom: the gain steps do. Look.reds' NGONVLook.Baked repeats these numbers.
LOOKS = {
    "nv_reaper": dict(
        saturation=-0.85, contrast=0.18, gain=(1.10, 0.97, 0.86), gamma=(1.0, 1.0, 1.0),
        shadow=(0.09, -0.015, -0.02), midtone=(0.02, 0.005, -0.01), highlight=(0.03, 0.02, -0.01),
        vigRadius=0.06, vigExp=4.0, fringe=0.5, burstIn=6.0, burstOut=4.0),
    "nv_nightcity": dict(
        saturation=-0.75, contrast=0.20, gain=(0.88, 1.04, 1.10), gamma=(1.0, 1.0, 1.0),
        shadow=(0.08, -0.02, -0.01), midtone=(-0.01, 0.015, 0.02), highlight=(-0.03, 0.03, 0.05),
        vigRadius=0.06, vigExp=4.0, fringe=0.6, burstIn=6.0, burstOut=4.0),
    "nv_thermal": dict(
        exposure=0.85, glow=2.2, scene=1.0,
        saturation=-1.0, contrast=0.40, gain=(1.18, 1.18, 1.18), gamma=(1.0, 1.0, 1.0),
        shadow=(-0.02, -0.01, 0.02), midtone=(0.0, 0.0, 0.0), highlight=(0.02, 0.02, 0.02),
        vigRadius=0.04, vigExp=3.0, fringe=0.3, burstIn=8.0, burstOut=5.0),
    # the later modes (static: the script retunes only the night, Night City, thermal and fusion files)
    "nv_fusion": dict(
        saturation=-0.6, contrast=0.25, gain=(1.05, 1.0, 0.92), gamma=(1.0, 1.0, 1.0),
        shadow=(0.02, -0.01, 0.04), midtone=(0.01, 0.0, 0.0), highlight=(0.06, 0.03, -0.02),
        vigRadius=0.05, vigExp=4.0, fringe=0.5, burstIn=6.0, burstOut=4.0),
    "nv_chrome": dict(
        exposure=0.7, glow=2.4, scene=0.95,
        saturation=-0.9, contrast=0.45, gain=(0.85, 0.95, 1.2), gamma=(1.0, 1.0, 1.0),
        shadow=(0.02, 0.0, 0.08), midtone=(0.0, 0.0, 0.03), highlight=(0.02, 0.04, 0.08),
        vigRadius=0.08, vigExp=5.0, fringe=1.0, burstIn=10.0, burstOut=6.0),
    "nv_net": dict(
        exposure=0.8, glow=2.0, scene=1.0,
        saturation=-0.85, contrast=0.35, gain=(0.85, 1.15, 0.95), gamma=(1.0, 1.0, 1.0),
        shadow=(-0.01, 0.05, 0.02), midtone=(0.0, 0.02, 0.0), highlight=(0.0, 0.06, 0.02),
        vigRadius=0.07, vigExp=4.5, fringe=0.8, burstIn=9.0, burstOut=6.0),
    "nv_echo": dict(
        exposure=0.55, glow=1.4, scene=0.9,
        saturation=-0.95, contrast=0.30, gain=(0.9, 0.95, 1.05), gamma=(1.0, 1.0, 1.0),
        shadow=(0.0, 0.01, 0.04), midtone=(0.0, 0.0, 0.01), highlight=(0.0, 0.02, 0.04),
        vigRadius=0.12, vigExp=5.0, fringe=0.4, burstIn=5.0, burstOut=3.0),
    "nv_deepscan": dict(
        exposure=1.1, glow=1.5, scene=1.05,
        saturation=-0.45, contrast=0.15, gain=(1.1, 1.0, 0.8), gamma=(1.0, 1.0, 1.0),
        shadow=(0.03, 0.01, -0.03), midtone=(0.01, 0.0, -0.01), highlight=(0.06, 0.04, -0.02),
        vigRadius=0.04, vigExp=3.0, fringe=0.4, burstIn=7.0, burstOut=4.0),
}
# gain step i (f = i / 9): exposure 1 + 3 f, glow 1 + 0.6 f, scene 1 + 0.15 f (rewritten from the settings at load)


def wk(*args):
    r = subprocess.run([WK, *args, "-v", "Minimal"], capture_output=True, text=True, errors="replace")
    tail = [l for l in (r.stdout + r.stderr).splitlines() if l.strip() and "%" not in l][-3:]
    if r.returncode not in (0, 3):
        raise SystemExit("WolvenKit %s failed (%d): %s" % (args[0], r.returncode, " | ".join(tail)))
    return tail


# ------------------------------------------------------------------------------------------------ templates
def templates():
    """{item $type: a deep copy of the first such item in the game templates}"""
    os.makedirs(VANILLA, exist_ok=True)
    for arc, inner in TEMPLATES:
        js = os.path.join(VANILLA, inner + ".json")
        if not os.path.exists(js):
            pattern = "^" + inner.replace("\\", "\\\\").replace(".", "\\.") + "$"
            wk("unbundle", os.path.join(GAME, arc), "-o", VANILLA, "-r", pattern)
            raw = os.path.join(VANILLA, inner)
            if not os.path.exists(raw):
                raise SystemExit("template not found in the game: " + inner)
            wk("convert", "s", raw)
            os.remove(raw)
        if not os.path.exists(js):
            raise SystemExit("template JSON missing: " + js)
    found = {}

    def walk(o):
        if isinstance(o, dict):
            t = o.get("$type", "")
            if t.startswith("effectTrackItem") and t not in found:
                found[t] = copy.deepcopy(o)
            for v in o.values():
                walk(v)
        elif isinstance(o, list):
            for v in o:
                walk(v)
    for _, inner in TEMPLATES:
        with open(os.path.join(VANILLA, inner + ".json"), "r", encoding="utf-8") as fh:
            walk(json.load(fh))
    need = ["effectTrackItemExposureScale", "effectTrackItemColorGradeV2", "effectTrackItemBloom",
            "effectTrackItemChromaticAberration", "effectTrackItemVignette", "effectTrackItemLoopMarker"]
    missing = [n for n in need if n not in found]
    if missing:
        raise SystemExit("templates lack: " + ", ".join(missing))
    return found


# ------------------------------------------------------------------------------------------------ evaluators
def cname(v="None"):
    return {"$type": "CName", "$storage": "string", "$value": v}


def vec(v, w=0.0):
    return {"$type": "Vector4", "W": w, "X": v[0], "Y": v[1], "Z": v[2]}


def fconst(value):
    return {"HandleId": "0", "Data": {"$type": "CEvaluatorFloatConst", "value": value}}


def fcurve(times, values):
    return {"HandleId": "0", "Data": {
        "$type": "CEvaluatorFloatCurve",
        "curves": {"InterpolationType": "Linear", "LinkType": "ESLT_Normal",
                   "Elements": [{"Point": t, "Value": v} for t, v in zip(times, values)]},
        "numberOfCurveSamples": 32}}


def vconst(v):
    return {"HandleId": "0", "Data": {"$type": "CEvaluatorVectorConst", "freeAxes": "FVA_Three", "spill": 1, "value": vec(v)}}


def vcurve(times, values):
    return {"HandleId": "0", "Data": {
        "$type": "CEvaluatorVectorCurve",
        "curves": {"InterpolationType": "Linear", "LinkType": "ESLT_Normal",
                   "Elements": [{"Point": t, "Value": vec(v)} for t, v in zip(times, values)]},
        "freeAxes": "FVA_Three", "numberOfCurveSamples": 32, "spill": 1}}


def hold5(neutral, hold):
    if isinstance(hold, (tuple, list)):
        flare = tuple(n + (h - n) * FLARE for n, h in zip(neutral, hold))
        return [tuple(neutral), flare, tuple(hold), tuple(hold), tuple(neutral)]
    return [neutral, neutral + (hold - neutral) * FLARE, hold, hold, neutral]


def hold4(neutral, hold):
    return [neutral, hold, hold, neutral]


def fparam(evaluator):
    return {"$type": "effectEffectParameterEvaluatorFloat", "evaluator": evaluator,
            "inputParameterIsPostMultiplier": 0, "inputParameterOverride": cname()}


def vparam(evaluator):
    return {"$type": "effectEffectParameterEvaluatorVector", "evaluator": evaluator, "inputParameterOverride": cname()}


def ruid(name, kind):
    """a stable 63-bit id per file and item"""
    return str(int(hashlib.sha1(("ngo_night_vision|%s|%s" % (name, kind)).encode()).hexdigest()[:15], 16))


def span(item, name, kind, begin, duration):
    item["ruid"] = ruid(name, kind)
    item["timeBegin"] = begin
    item["timeDuration"] = duration
    return item


# ------------------------------------------------------------------------------------------------ items
def exposure_item(tpl, name, length, curve):
    it = copy.deepcopy(tpl["effectTrackItemExposureScale"])
    it["scale"] = fparam(curve)
    it["useInitialCameraPosDirForFadeout"] = 0
    for k in ("fullEffectRadius", "fadeOutRadius", "fullyVisibleAngle", "fadeOutAngle"):
        it[k] = 0
    return span(it, name, "exposure", 0.0, length)


def grade_item(tpl, name, length, look):
    it = copy.deepcopy(tpl["effectTrackItemColorGradeV2"])
    zero3 = (0.0, 0.0, 0.0)
    one3 = (1.0, 1.0, 1.0)
    it["saturation"] = fparam(fcurve(T5, hold5(0.0, look["saturation"])))
    it["contrast"] = fparam(fcurve(T5, hold5(0.0, look["contrast"])))
    it["contrastPivot"] = fparam(fconst(-0.2))
    for k in ("brightness", "hue", "lowRange", "highRange"):
        it[k] = fparam(fconst(0.0))
    it["gain"] = vparam(vcurve(T5, hold5(one3, look["gain"])))
    it["gamma"] = vparam(vcurve(T5, hold5(one3, look["gamma"])))
    it["shadow"] = vparam(vcurve(T5, hold5(zero3, look["shadow"])))
    it["midtone"] = vparam(vcurve(T5, hold5(zero3, look["midtone"])))
    it["highlight"] = vparam(vcurve(T5, hold5(zero3, look["highlight"])))
    it["lift"] = vparam(vconst(zero3))
    it["offset"] = vparam(vconst(zero3))
    return span(it, name, "grade", 0.0, length)


def bloom_item(tpl, name, length, glow, scene):
    it = copy.deepcopy(tpl["effectTrackItemBloom"])
    it["override"] = 0
    it["bloomColorScale"] = fparam(glow)
    it["sceneColorScale"] = fparam(scene)
    return span(it, name, "bloom", 0.0, length)


def fringe_item(tpl, name, length, curve):
    it = copy.deepcopy(tpl["effectTrackItemChromaticAberration"])
    it["override"] = 0
    it["chromaticAberrationExp"] = fparam(fconst(2.0))
    it["chromaticAberrationOffset"] = fparam(curve)
    return span(it, name, "fringe", 0.0, length)


def vignette_item(tpl, name, length, radius, exp):
    it = copy.deepcopy(tpl["effectTrackItemVignette"])
    it["overrideColor"] = 0
    it["overrideRadiusAndExp"] = 0
    it["vignetteRadius"] = fparam(radius)
    it["vignetteExp"] = fparam(exp)
    it["color"]["evaluator"]["Data"]["value"] = {"$type": "Color", "Alpha": 255, "Blue": 0, "Green": 0, "Red": 0}
    return span(it, name, "vignette", 0.0, length)


def loop_item(tpl, name, loop):
    it = copy.deepcopy(tpl["effectTrackItemLoopMarker"])
    return span(it, name, "loop", loop[0], loop[1] - loop[0])


# ------------------------------------------------------------------------------------------------ the file
def renumber(items):
    """every handle in the file gets a fresh id, in the order WolvenKit reads them (items first, then the tracks)"""
    n = [0]

    def walk(o):
        if isinstance(o, dict):
            if "HandleId" in o:
                o["HandleId"] = str(n[0])
                n[0] += 1
            for k, v in o.items():
                if k != "HandleId":
                    walk(v)
        elif isinstance(o, list):
            for v in o:
                walk(v)
    wrapped = []
    for it in items:
        w = {"HandleId": "0", "Data": it}
        walk(w)
        wrapped.append(w)
    return wrapped, n[0]


def effect_doc(name, length, loop, items, header):
    events, nxt = renumber(items)
    tracks = []
    for w in events:
        tracks.append({"HandleId": str(nxt + 1 + len(tracks)), "Data": {"$type": "effectTrack", "items": [{"HandleRefId": w["HandleId"]}]}})
    root = {
        "$type": "worldEffect",
        "cookingPlatform": "PLATFORM_PC",
        "effectLoops": [{"$type": "effectLoopData", "startTime": loop[0], "endTime": loop[1]}] if loop else [],
        "events": events,
        "inputParameterNames": [],
        "length": length,
        "name": cname(),
        "trackRoot": {"HandleId": str(nxt), "Data": {"$type": "effectTrackGroup", "componentName": cname(), "tracks": tracks}},
    }
    doc = {"Header": dict(header), "Data": {"Version": 195, "BuildVersion": 0, "RootChunk": root, "EmbeddedFiles": []}}
    doc["Header"]["ArchiveFileName"] = os.path.join(REL, name + ".effect")
    return doc


def colour_effect(tpl, name, look, header):
    items = []
    if "exposure" in look:
        items.append(exposure_item(tpl, name, C_LEN, fcurve(T5, hold5(1.0, look["exposure"]))))
    items.append(grade_item(tpl, name, C_LEN, look))
    if "glow" in look:
        items.append(bloom_item(tpl, name, C_LEN, fcurve(T5, hold5(1.0, look["glow"])), fcurve(T5, hold5(1.0, look["scene"]))))
    items.append(fringe_item(tpl, name, C_LEN, fcurve(T6, [0.0, look["burstIn"], look["fringe"], look["fringe"], look["burstOut"], 0.0])))
    items.append(vignette_item(tpl, name, C_LEN, fcurve(T5, hold5(0.0, look["vigRadius"])), fcurve(T5, hold5(0.0, look["vigExp"]))))
    items.append(loop_item(tpl, name, C_LOOP))
    return effect_doc(name, C_LEN, C_LOOP, items, header)


def gain_effect(tpl, i, header):
    name = "nv_gain_%d" % i
    f = i / float(STEPS - 1)
    items = [exposure_item(tpl, name, G_LEN, fcurve(T4, hold4(1.0, 1.0 + 3.0 * f))),
             bloom_item(tpl, name, G_LEN, fcurve(T4, hold4(1.0, 1.0 + 0.6 * f)), fcurve(T4, hold4(1.0, 1.0 + 0.15 * f))),
             loop_item(tpl, name, G_LOOP)]
    return name, effect_doc(name, G_LEN, G_LOOP, items, header)


def glitch_effect(tpl, header, name, length, exp_t, exp_v, fr_t, fr_v, vig):
    items = [exposure_item(tpl, name, length, fcurve(exp_t, exp_v)),
             fringe_item(tpl, name, length, fcurve(fr_t, fr_v)),
             vignette_item(tpl, name, length, fcurve([0.0, 0.4, 1.0], [0.0, vig, 0.0]), fcurve([0.0, 0.4, 1.0], [0.0, 5.0, 0.0]))]
    return name, effect_doc(name, length, None, items, header)


def glitches(tpl, header):
    return [
        # every switch between modes
        glitch_effect(tpl, header, "nv_switch", S_LEN, [0.0, 0.15, 0.35, 0.55, 0.8, 1.0], [1.0, 0.35, 1.7, 0.6, 1.3, 1.0],
                      [0.0, 0.2, 0.45, 0.7, 1.0], [0.0, 14.0, 3.0, 10.0, 0.0], 0.12),
        # the charge ran out: a harder, longer collapse back to normal sight
        glitch_effect(tpl, header, "nv_drain", 0.9, [0.0, 0.08, 0.2, 0.32, 0.45, 0.6, 0.8, 1.0], [1.0, 0.2, 2.2, 0.1, 1.8, 0.4, 1.3, 1.0],
                      [0.0, 0.1, 0.3, 0.5, 0.75, 1.0], [0.0, 25.0, 5.0, 18.0, 6.0, 0.0], 0.25),
        # the key pressed while the charge is too low: a short stutter, nothing switches
        glitch_effect(tpl, header, "nv_refuse", 0.2, [0.0, 0.3, 0.6, 1.0], [1.0, 0.6, 1.3, 1.0],
                      [0.0, 0.35, 1.0], [0.0, 8.0, 0.0], 0.06),
    ]


def main():
    tpl = templates()
    with open(os.path.join(VANILLA, TEMPLATES[0][1] + ".json"), "r", encoding="utf-8") as fh:
        header = json.load(fh)["Header"]
    for d in (SRC, BUILD, CHECK):
        shutil.rmtree(d, ignore_errors=True)
    os.makedirs(SRC)
    raw = os.path.join(BUILD, NAME, REL)
    os.makedirs(raw)
    docs = [(n, colour_effect(tpl, n, look, header)) for n, look in LOOKS.items()]
    docs += [gain_effect(tpl, i, header) for i in range(STEPS)]
    docs += glitches(tpl, header)
    for name, doc in docs:
        js = os.path.join(SRC, name + ".effect.json")
        with open(js, "w", encoding="utf-8") as fh:
            json.dump(doc, fh, indent=1)
        wk("convert", "d", js, "-o", raw)
        if not os.path.exists(os.path.join(raw, name + ".effect")):
            raise SystemExit("WolvenKit did not write %s.effect" % name)
    print("effects: %d written (%s)" % (len(docs), ", ".join(n for n, _ in docs)))

    archive = os.path.join(BUILD, NAME + ".archive")
    wk("pack", os.path.join(BUILD, NAME), "-o", BUILD)
    if not os.path.exists(archive):
        raise SystemExit("no archive was written")
    os.makedirs(OUT, exist_ok=True)
    shutil.copy2(archive, os.path.join(OUT, NAME + ".archive"))
    print("archive: %s (%d bytes) -> %s" % (NAME, os.path.getsize(archive), OUT))

    # read back: open the archive again; every file must come back with the same items, timeline and values
    os.makedirs(CHECK)
    wk("unbundle", archive, "-o", CHECK)
    bad = 0
    for name, doc in docs:
        f = os.path.join(CHECK, REL, name + ".effect")
        if not os.path.exists(f):
            raise SystemExit("not in the archive: " + name)
        wk("convert", "s", f)
        with open(f + ".json", "r", encoding="utf-8") as fh:
            back = json.load(fh)["Data"]["RootChunk"]
        want = doc["Data"]["RootChunk"]

        def values(root):
            out = []

            def walk(o):
                if isinstance(o, dict):
                    if "Point" in o and "Value" in o:
                        v = o["Value"]
                        out.append(round(o["Point"], 4))
                        out.extend(round(v[k], 4) for k in "XYZ") if isinstance(v, dict) else out.append(round(v, 4))
                    elif o.get("$type", "").endswith("Const") and "value" in o and not isinstance(o["value"], dict):
                        out.append(round(o["value"], 4))
                    for k, v in o.items():
                        walk(v)
                elif isinstance(o, list):
                    for v in o:
                        walk(v)
            walk(root["events"])
            return out
        types = [e["Data"]["$type"].replace("effectTrackItem", "") for e in back["events"]]
        ok = (abs(back["length"] - want["length"]) < 1e-4 and len(back["effectLoops"]) == len(want["effectLoops"])
              and types == [e["Data"]["$type"].replace("effectTrackItem", "") for e in want["events"]]
              and values(back) == values(want))
        bad += 0 if ok else 1
        if not ok or name in LOOKS or name in ("nv_gain_0", "nv_gain_9", "nv_switch", "nv_drain", "nv_refuse"):
            print("read back %-13s %s: %s, length %.2f, loops %d" % (name, "OK" if ok else "MISMATCH", " ".join(types), back["length"], len(back["effectLoops"])))
    if bad:
        raise SystemExit("%d effect(s) did not read back as written" % bad)
    print("ALL OK (%d effects read back as written)" % len(docs))


if __name__ == "__main__":
    main()
