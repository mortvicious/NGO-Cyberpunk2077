r"""Public GitHub mirror of the NGO project (2026-12-13).

The project folder stays the one working copy (private history, held files). This tool copies the PUBLISHABLE part
into `_public\` (its own git repo, gitignored here), checks it, commits and pushes it. What may not go public is
decided in one place - the rules below plus `modules.json` ("public": false) - so a held file can never leak by a
careless `git add`.

  python -I dev_tools\publish.py build              copy + check into _public\, show what changed (no commit)
  python -I dev_tools\publish.py push "<message>"   build, commit in _public\ and push
  python -I dev_tools\publish.py release <slug>     zip the module (ngo.py zip), GitHub pre-release <slug>-v<version>
  python -I dev_tools\publish.py release --all      the same for every public module whose tag does not exist yet

exit 1 on a failed check (nothing committed).
"""
import fnmatch
import json
import os
import re
import shutil
import subprocess
import sys

TOOLS = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(TOOLS)
MIRROR = os.path.join(ROOT, "_public")
REPO = "NGO-Cyberpunk2077"

# never public, whatever git tracks (patterns on the repo-relative path with / separators)
EXCLUDE = [
    "dev_tools/retired/*",                         # Combat Evolved branch tools (carry its code), superseded tools
    "dev_tools/make_preem_cyberdeck_fix.py", "dev_tools/make_humanshield_fix.py",
    "dev_tools/make_sandevistan_dodge_fix.py", "dev_tools/make_lhud_fix.py", "dev_tools/make_nightcorp_fix.py",
    "dev_tools/make_sprintdoorhack_fix.py",        # fixes of other authors' files we may not release (personal)
    "dev_tools/test_preem_cyberdeck.lua", "dev_tools/test_sandevistan_dodge.lua",
    "dev_tools/make_hudpainter_preset.py",         # the held preset
    "dev_tools/kiroshinav_reaper_colours.py",      # edits another mod's data
    "Night Vision - design/effect/vanilla/*",      # extracted game files (reference only)
    "Night Vision - design/effect/check/*",        # read-back copies of our own archive
    "Sandevistan Protocol - design/icons/pack/_game/*",   # extracted game files
    "Sandevistan Protocol - design/icons/refs_prepared/*",
    "Sandevistan Protocol - design/icons/final/variants/*",   # 328 rejected variants: the 23 picks are enough
    "Sandevistan Protocol - design/sounds/*",      # candidate lists of other people's sounds (names, contacts)
    "NGO release/staging/*", "NGO release/upload/*", "NGO release/held - ask the author first/*", "NGO release/local/*",
    "migration/*", "CLAUDE.md", ".gitignore", "PUBLIC_README.md",
]
# not tracked in git, but public (pictures for the pages)
EXTRA = [
    "Sandevistan Protocol - design/tree_mockup.png",
    "Sandevistan Protocol - design/icons/final/*.png",
    "docs/*/images/*",
]
# a file holding one of these stops the publish
BLOCK = [
    (re.compile(rb"[A-Za-z0-9._%+-]+@(gmail|outlook|hotmail|yahoo|proton|icloud)\.[a-z]+", re.I), "an e-mail address"),
    (re.compile(rb"-----BEGIN [A-Z ]*PRIVATE KEY-----"), "a private key"),
    (re.compile(rb"\b(ghp|gho|github_pat)_[A-Za-z0-9_]{20,}"), "a GitHub token"),
    (re.compile(rb"\bsk-[A-Za-z0-9]{20,}"), "an API key"),
]
# private words (names, accounts) kept OUT of this public file: one per line in .publish_block (gitignored, never published)
_pb = os.path.join(ROOT, ".publish_block")
if os.path.isfile(_pb):
    for _w in open(_pb, encoding="utf-8").read().split():
        BLOCK.append((re.compile(re.escape(_w.encode("utf-8")), re.I), "a private word from .publish_block"))
GITIGNORE = "__pycache__/\n*.pyc\n_union/\n"


def run(args, cwd=None, check=True):
    r = subprocess.run(args, cwd=cwd, capture_output=True, text=True, errors="replace")
    if check and r.returncode != 0:
        sys.exit("%s failed: %s" % (" ".join(args[:3]), (r.stderr or r.stdout).strip()[-800:]))
    return r


def modules():
    return json.load(open(os.path.join(ROOT, "modules.json"), encoding="utf-8"))["modules"]


def selection():
    held = ["mods/%s/*" % m["name"] for m in modules() if not m.get("public")]
    tracked = run(["git", "-c", "core.quotepath=off", "ls-files", "-z"], cwd=ROOT).stdout.split("\0")
    files = set(f for f in tracked if f)
    for pat in EXTRA:
        base = pat.split("*")[0].rsplit("/", 1)[0]
        for dp, _, fs in os.walk(os.path.join(ROOT, base)):
            for f in fs:
                rel = os.path.relpath(os.path.join(dp, f), ROOT).replace(os.sep, "/")
                if fnmatch.fnmatch(rel, pat):
                    files.add(rel)
    out = sorted(f for f in files if os.path.isfile(os.path.join(ROOT, f))
                 and not any(fnmatch.fnmatch(f, p) for p in EXCLUDE + held))
    # every module folder is either published whole or held whole
    for m in modules():
        if m.get("public") and not any(f.startswith("mods/%s/" % m["name"]) for f in out):
            sys.exit("public module with no files: " + m["name"])
    return out


def build():
    files = selection()
    bad = []
    for rel in files:
        data = open(os.path.join(ROOT, rel), "rb").read()
        for rx, what in BLOCK:
            if rx.search(data):
                bad.append("%s: %s" % (rel, what))
    if bad:
        print("NOT published - private data found:\n  " + "\n  ".join(bad))
        sys.exit(1)
    if not os.path.isfile(os.path.join(ROOT, "PUBLIC_README.md")):
        sys.exit("PUBLIC_README.md is missing (it becomes the repo's README.md)")
    os.makedirs(MIRROR, exist_ok=True)
    want = set(files) | {"README.md", ".gitignore"}
    # the mirror is generated: a file no longer selected leaves it (git history keeps it)
    for dp, dirs, fs in os.walk(MIRROR):
        if ".git" in dirs:
            dirs.remove(".git")
        for f in fs:
            rel = os.path.relpath(os.path.join(dp, f), MIRROR).replace(os.sep, "/")
            if rel not in want:
                os.remove(os.path.join(dp, f))
    for rel in files:
        dst = os.path.join(MIRROR, rel)
        os.makedirs(os.path.dirname(dst), exist_ok=True)
        shutil.copy2(os.path.join(ROOT, rel), dst)
    shutil.copy2(os.path.join(ROOT, "PUBLIC_README.md"), os.path.join(MIRROR, "README.md"))
    open(os.path.join(MIRROR, ".gitignore"), "w", encoding="utf-8").write(GITIGNORE)
    for dp, dirs, fs in os.walk(MIRROR, topdown=False):   # empty folders
        if ".git" not in dp and dp != MIRROR and not os.listdir(dp):
            os.rmdir(dp)
    held = [m["name"] for m in modules() if not m.get("public")]
    print("mirror: %d files; held back: %s" % (len(files) + 2, ", ".join(held)))
    if not os.path.isdir(os.path.join(MIRROR, ".git")):
        run(["git", "init", "-b", "main"], cwd=MIRROR)
        run(["git", "config", "core.autocrlf", "false"], cwd=MIRROR)
        me = json.loads(run(["gh", "api", "user"]).stdout)
        run(["git", "config", "user.name", me["login"]], cwd=MIRROR)
        run(["git", "config", "user.email", "%d+%s@users.noreply.github.com" % (me["id"], me["login"])], cwd=MIRROR)
    run(["git", "add", "-A"], cwd=MIRROR)
    st = run(["git", "-c", "core.quotepath=off", "status", "--short"], cwd=MIRROR).stdout
    print(st if st.strip() else "(no change)")
    return bool(st.strip())


def push(msg):
    changed = build()
    if changed:
        run(["git", "commit", "-q", "-m", msg + "\n\nCo-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"], cwd=MIRROR)
    if run(["git", "remote"], cwd=MIRROR).stdout.strip() == "":
        desc = "NGO - Cyberpunk 2077 mods: enemy tactics, System Reaper HUD, Sandevistan rework, night vision (in development)"
        run(["gh", "repo", "create", REPO, "--public", "--source", MIRROR, "--description", desc, "--push"], cwd=MIRROR)
    else:
        run(["git", "push", "-q", "origin", "main"], cwd=MIRROR)
    url = run(["gh", "repo", "view", REPO, "--json", "url", "-q", ".url"], cwd=MIRROR).stdout.strip()
    print("pushed: " + url)


def release(slugs):
    for m in modules():
        if m["slug"] not in slugs:
            continue
        if not m.get("public"):
            sys.exit("held, not released: " + m["name"])
        tag = "%s-v%s" % (m["slug"], m["version"])
        if run(["gh", "release", "view", tag], cwd=MIRROR, check=False).returncode == 0:
            print("exists  " + tag)
            continue
        run([sys.executable, "-I", os.path.join(TOOLS, "ngo.py"), "zip", m["name"]])
        src = os.path.join(ROOT, "NGO release", "upload", m["name"] + ".zip")
        asset = os.path.join(ROOT, "NGO release", "upload", "%s %s.zip" % (m["name"], m["version"]))
        shutil.copy2(src, asset)
        notes = "%s\n\nInstall: drop the zip into Vortex, name the mod exactly **%s**, enable, deploy.\n\n" \
                "Under development - see docs/%s/README.md and CHANGELOG.md." % (m["summary"], m["name"], m["slug"])
        pre = ["--prerelease"] if m["version"].startswith("0.") else []
        run(["gh", "release", "create", tag, asset, "--title", "%s %s" % (m["name"], m["version"]),
             "--notes", notes, "--target", "main"] + pre, cwd=MIRROR)
        os.remove(asset)
        print("release " + tag)


if __name__ == "__main__":
    a = sys.argv[1:]
    if not a or a[0] not in ("build", "push", "release"):
        print(__doc__)
        sys.exit(1)
    if a[0] == "build":
        build()
    elif a[0] == "push":
        push(a[1] if len(a) > 1 else "update")
    else:
        release([m["slug"] for m in modules() if m.get("public")] if a[1:] == ["--all"] else a[1:])
