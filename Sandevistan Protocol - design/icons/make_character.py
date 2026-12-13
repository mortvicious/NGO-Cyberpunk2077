r"""Make a clean picture of one of the icons' heroes (the character reference).

    <ComfyUI python> -I make_character.py --hero ninja                      from words only (prompts.json's figure)
    <ComfyUI python> -I make_character.py --hero commando raw\Zero\Zero_3101.png   redraw him from a picture
    options: --variants 4  --seed 1  --text "..." (replace the whole request)

Writes character\candidates\<hero>_<seed>.png. Look at them and copy the best one to the hero's 'picture'
(character\commando.png, character\ninja.png). The picture is only sent with the icons when 'use_character'
is on (or --character); the words in prompts.json always are.

Every request also shows the model the tiled game icons, for the ink style.
"""
import argparse
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import generate as G  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "character", "candidates")

LOOK = ("Keep exactly the ink style of the game icons in the style reference: mostly a solid black silhouette carved out "
        "by thick white outlines and a few blocky white highlights. His head is a smooth solid black shape with a white "
        "outline: no eyes, no face, no features. Brutal, dark. Pure black background, white ink only, no text, no frame.")
FROM_PICTURE = ("Redraw only the main figure from the last reference picture, completely alone: full body from head to "
                "feet, standing in a strong wide three-quarter stance, arms slightly away from the body, nothing in his "
                "hands. Remove every other person, ghost silhouettes, weapons and speed lines. ")
FROM_WORDS = ("A character reference drawing of {figure}, completely alone: full body from head to feet, standing in a "
              "strong wide three-quarter stance, arms slightly away from the body. ")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("source", nargs="?", help="picture to take the figure from (optional)")
    ap.add_argument("--hero", required=True, help="hero name in prompts.json (e.g. ninja, commando)")
    ap.add_argument("--variants", type=int, default=4)
    ap.add_argument("--seed", type=int, default=1)
    ap.add_argument("--text", help="the whole request, instead of the built-in one")
    ap.add_argument("--host", default="127.0.0.1:8188")
    a = ap.parse_args()
    cfg = json.load(open(os.path.join(HERE, "prompts.json"), encoding="utf-8"))
    if a.hero not in cfg["heroes"]:
        sys.exit(f"Unknown hero '{a.hero}'. prompts.json has: {', '.join(cfg['heroes'])}")
    figure = cfg["heroes"][a.hero]["figure"]
    text = a.text or ((FROM_PICTURE if a.source else FROM_WORDS.format(figure=figure)) + LOOK)

    g_args = argparse.Namespace(model=G.MODEL, text_encoder=G.TEXT_ENCODER, vae=G.VAE, steps=G.STEPS,
                                guidance=G.GUIDANCE, size=G.SIZE, ref_mp=0.6)
    comfy = G.Comfy(a.host)
    try:
        comfy.get("/system_stats")
    except OSError:
        sys.exit(f"ComfyUI is not answering on {a.host}. Start run_nvidia_gpu.bat first.")
    style = G.prepare_ref("COLLAGE")
    names = [comfy.upload(style, "sp_" + os.path.basename(style))]
    mps = [0.6]
    if a.source:
        names.append(comfy.upload(a.source, "sp_charsrc_" + os.path.basename(a.source).replace(" ", "_")))
        mps.append(1.0)
    os.makedirs(OUT, exist_ok=True)
    for seed in range(a.seed, a.seed + a.variants):
        png = comfy.run(G.build_graph(text, names, seed, g_args, mps))
        out = os.path.join(OUT, f"{a.hero}_{seed}.png")
        open(out, "wb").write(png)
        print(f"  ok {a.hero} seed {seed} -> character\\candidates\\{a.hero}_{seed}.png")
    print(f"Copy the best one to {cfg['heroes'][a.hero].get('picture', 'character/' + a.hero + '.png')}")


if __name__ == "__main__":
    main()
