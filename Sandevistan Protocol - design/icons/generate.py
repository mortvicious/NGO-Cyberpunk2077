r"""Generate raw icon pictures with ComfyUI (FLUX.2 klein), one or more seeds per icon.

ComfyUI must be running (run_nvidia_gpu.bat; the page http://127.0.0.1:8188 opens) and the game closed
(it takes almost all of the graphics card's memory).

    <ComfyUI python> -I generate.py                     every icon in prompts.json
    <ComfyUI python> -I generate.py Afterstep Zero      only these
    <ComfyUI python> -I generate.py Afterstep --variants 8 --seed 5000
    <ComfyUI python> -I generate.py --kind master       all icons of one kind
    <ComfyUI python> -I generate.py Afterstep --steps 8 --model flux-2-klein-9b-fp8.safetensors

Each picture lands in raw\<Icon_Name>\<Icon_Name>_<seed>.png. A picture that is already there is
skipped (delete it, or use another seed, to make it again). Then run postprocess.py.

The graph sent to ComfyUI is written to workflow_api_last.json (the exact last request, for checking).
"""
import argparse
import io
import json
import os
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
import uuid
import zlib

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
RAW = os.path.join(HERE, "raw")
GAME = os.path.join(HERE, "..", "native_perk_icons", "reflexes")
PREP = os.path.join(HERE, "refs_prepared")

MODEL = "flux-2-klein-9b-fp8.safetensors"            # models\diffusion_models
TEXT_ENCODER = "qwen_3_8b_fp8mixed.safetensors"      # models\text_encoders
VAE = "flux2-vae.safetensors"                        # models\vae
STEPS = 4            # klein is distilled: 4 steps; more gives little
GUIDANCE = 1.0       # distilled model: CFG 1
SIZE = 1024          # generated square, px (finished icons are made from it by postprocess.py)
REF_SIZE = 768       # reference pictures are scaled to this before they go in


def safe(name):
    return name.replace(" ", "_").replace("/", "_")


class Comfy:
    def __init__(self, host):
        self.base = f"http://{host}"
        self.client = str(uuid.uuid4())

    def get(self, path):
        with urllib.request.urlopen(self.base + path, timeout=60) as r:
            return r.read()

    def post_json(self, path, data):
        req = urllib.request.Request(self.base + path, json.dumps(data).encode(), {"Content-Type": "application/json"})
        try:
            with urllib.request.urlopen(req, timeout=60) as r:
                return json.loads(r.read())
        except urllib.error.HTTPError as e:
            sys.exit(f"ComfyUI refused the request: {e.code}\n{e.read().decode(errors='replace')[:3000]}")

    def upload(self, path, name):
        boundary = uuid.uuid4().hex
        body = io.BytesIO()
        for k, v in (("overwrite", "true"), ("type", "input")):
            body.write(f"--{boundary}\r\nContent-Disposition: form-data; name=\"{k}\"\r\n\r\n{v}\r\n".encode())
        body.write(f"--{boundary}\r\nContent-Disposition: form-data; name=\"image\"; filename=\"{name}\"\r\n"
                   f"Content-Type: image/png\r\n\r\n".encode())
        body.write(open(path, "rb").read())
        body.write(f"\r\n--{boundary}--\r\n".encode())
        req = urllib.request.Request(self.base + "/upload/image", body.getvalue(),
                                     {"Content-Type": f"multipart/form-data; boundary={boundary}"})
        with urllib.request.urlopen(req, timeout=60) as r:
            return json.loads(r.read())["name"]

    def run(self, graph):
        pid = self.post_json("/prompt", {"prompt": graph, "client_id": self.client})["prompt_id"]
        while True:
            hist = json.loads(self.get(f"/history/{pid}"))
            if pid in hist:
                h = hist[pid]
                st = h.get("status", {})
                if st.get("status_str") == "error":
                    msgs = [m for m in st.get("messages", []) if m[0] == "execution_error"]
                    sys.exit(f"ComfyUI error: {json.dumps(msgs, indent=1)[:3000]}")
                for out in h["outputs"].values():
                    for im in out.get("images", []):
                        q = urllib.parse.urlencode({"filename": im["filename"], "subfolder": im["subfolder"],
                                                    "type": im["type"]})
                        return self.get(f"/view?{q}")
                sys.exit("ComfyUI finished but returned no picture.")
            time.sleep(0.5)


def ink(fn, box):
    """A game icon as white ink on black (its alpha is the ink), fitted into a box x box square."""
    if os.path.exists(os.path.join(HERE, fn)):   # a picture of ours (e.g. liked/x.png): white ink on black already
        a = Image.open(os.path.join(HERE, fn)).convert("L")
    else:
        a = Image.open(os.path.join(GAME, fn)).convert("RGBA").getchannel("A")   # exports are premultiplied
    s = box / max(a.size)
    a = a.resize((max(1, round(a.width * s)), max(1, round(a.height * s))), Image.LANCZOS)
    out = Image.new("L", (box, box), 0)
    out.paste(a, ((box - a.width) // 2, (box - a.height) // 2))
    return out


def prepare_ref(fn):
    """A reference picture ready to upload.

    'COLLAGE' = every game icon of the folder tiled in one picture (style without one pose to copy);
    'COLLAGE:a.png,b.png,...' = only those; 'COLLAGE+liked/x.png,...' = every game icon plus those pictures of
    ours as more tiles; anything else = that single game icon, enlarged, on black."""
    os.makedirs(PREP, exist_ok=True)
    if fn.startswith("COLLAGE"):
        names = fn[8:].split(",") if fn.startswith("COLLAGE:") else sorted(
            f for f in os.listdir(GAME) if f.endswith(".png") and not f.startswith("_"))
        if fn.startswith("COLLAGE+"):
            names += fn[8:].split(",")
        cols = int(len(names) ** 0.5 + 0.999)
        rows = (len(names) + cols - 1) // cols
        cell = REF_SIZE // cols
        sheet = Image.new("L", (cell * cols, cell * rows), 0)
        for i, n in enumerate(names):
            sheet.paste(ink(n, int(cell * 0.92)), ((i % cols) * cell + cell * 4 // 100, (i // cols) * cell + cell * 4 // 100))
        out = os.path.join(PREP, "collage_%d_%08x.png" % (len(names), zlib.crc32(",".join(names).encode())))
        sheet.convert("RGB").save(out)
        return out
    out = os.path.join(PREP, fn)
    if not os.path.exists(out):
        ink(fn, REF_SIZE).convert("RGB").save(out)
    return out


def build_graph(text, ref_names, seed, a, mps=None):
    g = {
        "1": {"class_type": "UNETLoader", "inputs": {"unet_name": a.model, "weight_dtype": "default"}},
        "2": {"class_type": "CLIPLoader", "inputs": {"clip_name": a.text_encoder, "type": "flux2", "device": "default"}},
        "3": {"class_type": "VAELoader", "inputs": {"vae_name": a.vae}},
        "4": {"class_type": "CLIPTextEncode", "inputs": {"text": text, "clip": ["2", 0]}},
    }
    # As ComfyUI's own FLUX.2 klein edit template: every reference latent goes on the text AND on the
    # zeroed negative.
    g["5"] = {"class_type": "ConditioningZeroOut", "inputs": {"conditioning": ["4", 0]}}
    cond, neg = ["4", 0], ["5", 0]
    for i, name in enumerate(ref_names):
        n = 10 + i * 5
        g[str(n)] = {"class_type": "LoadImage", "inputs": {"image": name}}
        g[str(n + 1)] = {"class_type": "ImageScaleToTotalPixels",
                         "inputs": {"image": [str(n), 0], "upscale_method": "lanczos", "megapixels": (mps[i] if mps else a.ref_mp),
                                    "resolution_steps": 16}}
        g[str(n + 2)] = {"class_type": "VAEEncode", "inputs": {"pixels": [str(n + 1), 0], "vae": ["3", 0]}}
        g[str(n + 3)] = {"class_type": "ReferenceLatent", "inputs": {"conditioning": cond, "latent": [str(n + 2), 0]}}
        g[str(n + 4)] = {"class_type": "ReferenceLatent", "inputs": {"conditioning": neg, "latent": [str(n + 2), 0]}}
        cond, neg = [str(n + 3), 0], [str(n + 4), 0]
    g.update({
        "6": {"class_type": "EmptyFlux2LatentImage", "inputs": {"width": a.size, "height": a.size, "batch_size": 1}},
        "7": {"class_type": "Flux2Scheduler", "inputs": {"steps": a.steps, "width": a.size, "height": a.size}},
        "8": {"class_type": "RandomNoise", "inputs": {"noise_seed": seed}},
        "9": {"class_type": "KSamplerSelect", "inputs": {"sampler_name": "euler"}},
        "50": {"class_type": "CFGGuider", "inputs": {"model": ["1", 0], "positive": cond, "negative": neg,
                                                     "cfg": a.guidance}},
        "51": {"class_type": "SamplerCustomAdvanced", "inputs": {"noise": ["8", 0], "guider": ["50", 0],
                                                                 "sampler": ["9", 0], "sigmas": ["7", 0],
                                                                 "latent_image": ["6", 0]}},
        "52": {"class_type": "VAEDecode", "inputs": {"samples": ["51", 0], "vae": ["3", 0]}},
        # PreviewImage: ComfyUI keeps only a temporary copy; the script saves the picture into raw\ itself.
        "53": {"class_type": "PreviewImage", "inputs": {"images": ["52", 0]}},
    })
    return g


def character_of(cfg, icon, a=None):
    """The hero picture for this icon, or None."""
    if getattr(a, "no_character", False) or icon.get("character") is False:
        return None
    on = getattr(a, "character", False) or icon.get("character") is True or cfg.get("use_character", False)
    c = hero_of(cfg, icon, a).get("picture")
    return os.path.join(HERE, c) if on and c else None


def hero_of(cfg, icon, a=None):
    """The hero entry (figure words, picture) for this icon."""
    name = getattr(a, "hero", None) or icon.get("hero") or next(iter(cfg["heroes"]))
    if name not in cfg["heroes"]:
        sys.exit(f"Unknown hero '{name}'. prompts.json has: {', '.join(cfg['heroes'])}")
    return cfg["heroes"][name]


def cfg_styles():
    return json.load(open(os.path.join(HERE, "prompts.json"), encoding="utf-8")).get("styles", {})


def idea_of(icon, k):
    """Variant k of an icon: idea 0 is its own scene / hero, ideas 1.. come from 'alts' (cycled)."""
    ideas = [{}] + list(icon.get("alts", []))
    return {**icon, **ideas[k % len(ideas)]}, k % len(ideas)


def prompt_text(cfg, icon, a=None):
    scene = icon["scene"].replace("FIGURE", hero_of(cfg, icon, a)["figure"])
    style = cfg.get("styles", {}).get(getattr(a, "style", None) or "", {})
    parts = [style.get("style_prefix", cfg["style_prefix"]), scene]
    if character_of(cfg, icon, a):
        parts.append(cfg.get("character_text", ""))
    if icon.get("pose"):
        parts.append("Give the figure exactly the body pose of the person in the last reference image, "
                     "but draw it in the ink style.")
    if icon["kind"] == "master":
        parts.append(cfg["master_suffix"])
    if icon.get("dark"):
        parts.append(cfg["dark_suffix"])
    parts.append(cfg["style_suffix"])
    return " ".join(parts)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("names", nargs="*", help="icon names from prompts.json (default: all)")
    ap.add_argument("--kind", choices=["milestone", "perk", "master"])
    ap.add_argument("--variants", type=int, help="seeds per icon (default: from prompts.json)")
    ap.add_argument("--seed", type=int, help="first seed (default: from prompts.json)")
    ap.add_argument("--steps", type=int, default=STEPS)
    ap.add_argument("--guidance", type=float, default=GUIDANCE)
    ap.add_argument("--size", type=int, default=SIZE)
    ap.add_argument("--ref-mp", type=float, default=0.6, help="megapixels each reference picture is scaled to")
    ap.add_argument("--hero", help="use this hero for every icon of the run (e.g. ninja, commando)")
    ap.add_argument("--tag", default="", help="added to the file names, e.g. --tag ninja -> Afterstep_ninja_1001.png")
    ap.add_argument("--style", help="a look from prompts.json's 'styles' (e.g. stencil); files get it as tag")
    ap.add_argument("--seeds", help="exact seeds, comma-separated (instead of seed + variants)")
    ap.add_argument("--character", action="store_true", help="send the hero picture with every icon")
    ap.add_argument("--no-character", action="store_true", help="never send the hero picture")
    ap.add_argument("--char-mp", type=float, help="megapixels of the hero picture (smaller = he copies its stance less; "
                    "default: prompts.json's character_mp, else 0.6)")
    ap.add_argument("--refs", type=int, help="use only the first N style references of the kind")
    ap.add_argument("--ref", action="append", help="style reference(s) to use instead of prompts.json's "
                    "(a file in native_perk_icons\reflexes, or COLLAGE)")
    ap.add_argument("--model", default=MODEL)
    ap.add_argument("--text-encoder", default=TEXT_ENCODER)
    ap.add_argument("--vae", default=VAE)
    ap.add_argument("--host", default="127.0.0.1:8188")
    a = ap.parse_args()
    if a.style and a.style not in cfg_styles():
        sys.exit(f"Unknown style '{a.style}'. prompts.json has: {', '.join(cfg_styles()) or 'none'}")
    if a.style and not a.tag:
        a.tag = a.style

    cfg = json.load(open(os.path.join(HERE, "prompts.json"), encoding="utf-8"))
    icons = [i for i in cfg["icons"]
             if (not a.names or i["name"] in a.names or safe(i["name"]) in a.names)
             and (not a.kind or i["kind"] == a.kind)]
    if not icons:
        sys.exit("No icon matches. Names are as in prompts.json, e.g. \"Closing Distance\" or Closing_Distance.")
    comfy = Comfy(a.host)
    try:
        comfy.get("/system_stats")
    except OSError:
        sys.exit(f"ComfyUI is not answering on {a.host}. Start run_nvidia_gpu.bat first.")

    uploaded = {}
    for icon in icons:
        base = cfg.get("styles", {}).get(a.style or "", {}).get("base_refs")
        refs = [prepare_ref(fn) for fn in (a.ref or base or icon.get("refs") or cfg["refs"][icon["kind"]])[:a.refs]]
        if character_of(cfg, icon, a):
            refs.append(character_of(cfg, icon, a))
        if icon.get("pose"):
            refs.append(os.path.join(HERE, icon["pose"]))
        mps = [a.ref_mp] * len(refs)
        style = cfg.get("styles", {}).get(a.style or "", {})
        for extra in style.get("refs", []):  # after the game-icon refs, before hero / pose
            at = len(refs) - (1 if icon.get("pose") else 0) - (1 if character_of(cfg, icon, a) else 0)
            refs.insert(at, os.path.join(HERE, extra))
            mps.insert(at, style.get("ref_mp", a.ref_mp))
        if character_of(cfg, icon, a):
            mps[len(refs) - 1 - (1 if icon.get("pose") else 0)] = a.char_mp or cfg.get("character_mp", a.ref_mp)
        names = []
        for p in refs:
            if p not in uploaded:
                uploaded[p] = comfy.upload(p, "sp_" + os.path.basename(p).replace(" ", "_"))
            names.append(uploaded[p])
        folder = os.path.join(RAW, safe(icon["name"]))
        os.makedirs(folder, exist_ok=True)
        first = a.seed if a.seed is not None else icon["seed"]
        seeds = ([int(x) for x in a.seeds.split(",")] if a.seeds
                 else range(first, first + (a.variants or icon.get("variants", 4))))
        for seed in seeds:
            text = prompt_text(cfg, idea_of(icon, seed - icon["seed"])[0], a)
            tag = f"{a.tag}_" if a.tag else ""
            out = os.path.join(folder, f"{safe(icon['name'])}_{tag}{seed}.png")
            if os.path.exists(out):
                print(f"  -- {icon['name']} seed {seed}: already there")
                continue
            graph = build_graph(text, names, seed, a, mps)
            json.dump(graph, open(os.path.join(HERE, "workflow_api_last.json"), "w", encoding="utf-8"), indent=1)
            t = time.time()
            png = comfy.run(graph)
            open(out, "wb").write(png)
            print(f"  ok {icon['name']} seed {seed}: {time.time() - t:.1f} s -> raw\\{safe(icon['name'])}\\{os.path.basename(out)}")
    print("Done. Next: postprocess.py")


if __name__ == "__main__":
    main()
