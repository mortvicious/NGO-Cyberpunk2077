r"""NGO - the one tool for the module sources (2026-12-13, replaces deploy_all / deploy_reds_checked / deploy_ca /
deploy_sp / check_sandevistan_protocol / make_zip / make_sp_zip / check_main_profile).

Sources: mods\NGO - <module>\ - each folder is exactly what Vortex installs (archive\ bin\ r6\ at its top), and each
is its own Vortex mod with a staging folder of the same name. Edit there, nowhere else.

  python -I dev_tools\ngo.py check [--bare]     compile every module's scripts with everything installed (allowed while
                                                the game runs; writes nothing). --bare: also each script module alone
                                                (game + frameworks only), which compiles the "not installed" halves
  python -I dev_tools\ngo.py deploy             game closed: compile if any script changed, then every file of every
                                                module into its Vortex staging folder (in place) and the game file a
                                                hard link to it; a full table check at the end
  python -I dev_tools\ngo.py deploy --lua-while-running   only .lua / .json files, allowed while the game runs (CET
                                                reloads Lua mods on its own reload button)
  python -I dev_tools\ngo.py test               every Lua test + the HUD tests, one summary
  python -I dev_tools\ngo.py verify             the migration's byte check (migration_baseline.py compare)
  python -I dev_tools\ngo.py zip [<module>]     Vortex zips of the modules into NGO release\upload\ (personal and the
                                                held preset go to NGO release\local\ / held\), checked against the folder

exit codes: 0 fine, 1 failed (compile / test / mismatch), 2 the game is running.
"""
import hashlib
import json
import os
import shutil
import subprocess
import sys
import tempfile
import time

TOOLS = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(TOOLS)
MODS = os.path.join(ROOT, "mods")
GAME = r"C:\Program Files (x86)\Steam\steamapps\common\Cyberpunk 2077"
STAGING = r"C:\Users\user\AppData\Roaming\Vortex\cyberpunk2077\mods"
LIVE = os.path.join(GAME, "r6", "scripts")
WORK = os.path.join(TOOLS, "redscheck")
SCC = os.path.join(WORK, "bin", "scc.exe")
BACKUPS = r"C:\Users\user\Documents\CP2077_mod_backups"
STAMP = os.path.join(WORK, "checked_ngo.json")
PERSONAL = "NGO - personal (not released)"
HELD = ["NGO - HUD Painter preset System Reaper"]
# installed but switched off by the player: their folders hold only Vortex markers; skipped if anything is left
SWITCHED_OFF = ["TDO", "EnemySandevistanRework"]
# what one script module needs when compiled alone (bare)
FRAME_PLUGINS = ["Codeware", "mod_settings", "RedFunctions", "TweakXL", "ArchiveXL"]
FRAME_R6 = ["RedFileSystem"]
MARKERS = ("__folder_managed_by_vortex", "vortex.deployment")


# ------------------------------------------------------------------------------------------------ basics
def sha(path):
    h = hashlib.sha1()
    with open(path, "rb") as f:
        for b in iter(lambda: f.read(1 << 20), b""):
            h.update(b)
    return h.hexdigest()


def running():
    out = subprocess.run(["tasklist", "/FI", "IMAGENAME eq Cyberpunk2077.exe"], capture_output=True, text=True).stdout
    return "Cyberpunk2077.exe" in out


def other_version(path):
    """a plugin that ships scripts per game version (Sandevistan Addons: scripts\\2.31, scripts\\2.5) loads only 2.5"""
    import re
    parts = [x.lower() for x in os.path.normpath(path).split(os.sep)]
    for i, x in enumerate(parts[:-1]):
        if x == "scripts" and i + 1 < len(parts) - 1 and re.fullmatch(r"\d+\.\d+", parts[i + 1]) and parts[i + 1] != "2.5":
            return True
    return False


def modules():
    return sorted(n for n in os.listdir(MODS) if n.startswith("NGO - ") and os.path.isdir(os.path.join(MODS, n)))


def files(module):
    base = os.path.join(MODS, module)
    out = []
    for dp, dirs, fs in os.walk(base):
        dirs.sort()
        for f in sorted(fs):
            out.append(os.path.relpath(os.path.join(dp, f), base))
    return out


def all_files():
    """[(module, rel)], and stops when one path is in two modules"""
    seen, out, dup = {}, [], []
    for m in modules():
        for rel in files(m):
            k = os.path.normcase(rel)
            if k in seen:
                dup.append("%s in %s and %s" % (rel, seen[k], m))
            seen[k] = m
            out.append((m, rel))
    if dup:
        sys.exit("one path in two modules - the game can hold only one:\n  " + "\n  ".join(dup))
    return out


def plugin_scripts(only=None):
    base = os.path.join(GAME, "red4ext", "plugins")
    out = []
    for dp, _, fs in os.walk(base):
        top = os.path.relpath(dp, base).split(os.sep)[0]
        if only is not None and top not in only:
            continue
        out += [os.path.join(dp, f) for f in fs if f.lower().endswith(".reds") and not other_version(os.path.join(dp, f))]
    return sorted(out)


SKIP = set()   # modules left out of this run (deploy: not installed in Vortex yet)


def module_reds():
    """{rel under r6\\scripts: source path} over every module (but SKIP)"""
    out = {}
    for m, rel in all_files():
        if m in SKIP:
            continue
        parts = rel.split(os.sep)
        if len(parts) > 2 and parts[0].lower() == "r6" and parts[1].lower() == "scripts" and rel.lower().endswith(".reds"):
            out[os.path.join(*parts[2:])] = os.path.join(MODS, m, rel)
    return out


# ------------------------------------------------------------------------------------------------ compile
def scc(scripts, extra, label, low):
    paths = os.path.join(os.path.dirname(scripts), "paths.txt")
    with open(paths, "w", encoding="utf-8") as fh:
        fh.write("\n".join(extra) + ("\n" if extra else ""))
    cache = os.path.join(os.path.dirname(scripts), "cache")
    os.makedirs(cache, exist_ok=True)
    shutil.copy2(os.path.join(GAME, "r6", "cache", "final.redscripts"), os.path.join(cache, "final.redscripts"))
    r = subprocess.run([SCC, "-compile", scripts, "-customCacheDir", cache, "-compilePathsFile", paths], cwd=WORK,
                       capture_output=True, text=True, errors="replace",
                       creationflags=subprocess.BELOW_NORMAL_PRIORITY_CLASS if low else 0)
    log = (r.stdout or "") + (r.stderr or "")
    with open(os.path.join(WORK, "ngo_out_%s.txt" % label.replace(" ", "_")), "w", encoding="utf-8") as fh:
        fh.write(log)
    errors = [l for l in log.splitlines() if l.startswith("[ERROR")]
    ok = "Output successfully saved" in log and not errors
    if not ok:
        show, on = [], False
        for l in log.splitlines():
            if l.startswith("[ERROR"):
                on = True
            elif l.startswith("[INFO") or l.startswith("[WARN"):
                on = False
            if on:
                show.append(l)
        print("\n".join(show[:40]) if show else "\n".join(log.splitlines()[-12:]))
    return ok


def fingerprint(ours):
    h = hashlib.sha1()
    mine = set(os.path.normcase(r) for r in ours)
    for rel in sorted(ours):
        h.update(("M|%s|%s\n" % (rel, sha(ours[rel]))).encode("utf-8"))
    for tag, root in (("L", LIVE), ("X", os.path.join(GAME, "red4ext", "plugins"))):
        rows = []
        for dp, _, fs in os.walk(root):
            for f in fs:
                full = os.path.join(dp, f)
                rel = os.path.relpath(full, root)
                if not f.lower().endswith(".reds") or (tag == "X" and other_version(full)) or (tag == "L" and os.path.normcase(rel) in mine):
                    continue
                st = os.stat(full)
                rows.append("%s|%s|%d|%d" % (tag, rel, st.st_size, st.st_mtime_ns))
        h.update("\n".join(sorted(rows)).encode("utf-8"))
    st = os.stat(os.path.join(GAME, "r6", "cache", "final.redscripts"))
    h.update(("C|%d|%d" % (st.st_size, st.st_mtime_ns)).encode("utf-8"))
    return h.hexdigest()


def check(low=True, force=False):
    """every installed script with every module's on top; remembered by fingerprint"""
    ours = module_reds()
    mark = fingerprint(ours)
    try:
        seen = json.load(open(STAMP, encoding="utf-8"))
        if seen.get("fingerprint") == mark and not force:
            print("compile: not needed - this exact set compiled at %s" % seen.get("when"))
            return True
    except (OSError, ValueError):
        pass
    os.makedirs(WORK, exist_ok=True)
    for old in os.listdir(WORK):
        if old.startswith("ngo_with_"):
            shutil.rmtree(os.path.join(WORK, old), ignore_errors=True)
    tmp = tempfile.mkdtemp(prefix="ngo_with_", dir=WORK)
    scripts = os.path.join(tmp, "scripts")
    n = 0
    for dp, _, fs in os.walk(LIVE):
        rel_dir = os.path.relpath(dp, LIVE)
        if rel_dir.split(os.sep)[0] in SWITCHED_OFF:
            continue
        for f in fs:
            if f.lower().endswith(".reds"):
                out = os.path.join(scripts, rel_dir, f)
                os.makedirs(os.path.dirname(out), exist_ok=True)
                shutil.copy2(os.path.join(dp, f), out)
                n += 1
    for rel, src in ours.items():
        out = os.path.join(scripts, rel)
        os.makedirs(os.path.dirname(out), exist_ok=True)
        shutil.copy2(src, out)
    extra = plugin_scripts()
    ok = scc(scripts, extra, "with", low)
    print("compile with everything installed: %s (%d installed scripts, %d of the modules, %d plugin scripts)"
          % ("OK" if ok else "FAILED", n, len(ours), len(extra)))
    shutil.rmtree(tmp, ignore_errors=True)
    if ok:
        json.dump({"fingerprint": mark, "when": time.strftime("%Y-%m-%d %H:%M:%S")}, open(STAMP, "w", encoding="utf-8"))
    return ok


def check_bare(module):
    tmp = tempfile.mkdtemp(prefix="ngo_bare_", dir=WORK)
    try:
        scripts = os.path.join(tmp, "scripts")
        os.makedirs(scripts)
        for top in FRAME_R6:
            src = os.path.join(LIVE, top)
            if os.path.isdir(src):
                shutil.copytree(src, os.path.join(scripts, top))
        base = os.path.join(MODS, module, "r6", "scripts")
        n = 0
        for dp, _, fs in os.walk(base):
            for f in fs:
                if f.lower().endswith(".reds"):
                    out = os.path.join(scripts, "ngo", os.path.relpath(os.path.join(dp, f), base))
                    os.makedirs(os.path.dirname(out), exist_ok=True)
                    shutil.copy2(os.path.join(dp, f), out)
                    n += 1
        ok = scc(scripts, plugin_scripts(only=FRAME_PLUGINS), "bare " + module, True)
        print("compile %-44s alone: %s (%d script files)" % (module, "OK" if ok else "FAILED", n))
        return ok
    finally:
        shutil.rmtree(tmp, ignore_errors=True)


def cmd_check():
    all_files()
    ok = check(force="--force" in sys.argv)
    if "--bare" in sys.argv:
        for m in modules():
            if m != PERSONAL and os.path.isdir(os.path.join(MODS, m, "r6", "scripts")) and any(
                    r.lower().endswith(".reds") for r in files(m)):
                ok = check_bare(m) and ok
    print("ALL OK" if ok else "FAILED")
    return 0 if ok else 1


# ------------------------------------------------------------------------------------------------ deploy
def write_in_place(path, data):
    with open(path, "r+b") as fh:
        fh.seek(0)
        fh.write(data)
        fh.truncate()


def cmd_deploy():
    lua_only = "--lua-while-running" in sys.argv
    if running() and not lua_only:
        print("the game is running: nothing written (scripts, archives and tweaks need it closed; "
              "--lua-while-running writes .lua / .json only)")
        return 2
    items = all_files()
    missing = [m for m in modules() if not os.path.isdir(os.path.join(STAGING, m))]
    if missing:
        # a module still being built, or not installed yet: left out of the compile and the write, the rest goes on
        print("left out - not installed in Vortex yet (install its zip from ngo.py zip once): " + ", ".join(missing))
        SKIP.update(missing)
        items = [(m, r) for m, r in items if m not in SKIP]
    if lua_only:
        items = [(m, r) for m, r in items if r.lower().endswith((".lua", ".json"))]
    else:
        changed = [rel for rel, src in module_reds().items()
                   if not os.path.exists(os.path.join(LIVE, rel)) or sha(os.path.join(LIVE, rel)) != sha(src)]
        if changed:
            print("scripts changed: " + ", ".join(changed))
            if not check(low=False):
                print("the scripts do not compile: nothing written")
                return 1
            if running():
                print("the game was started meanwhile: nothing written")
                return 2
    wrote = relinked = 0
    bad = []
    for m, rel in items:
        src = os.path.join(MODS, m, rel)
        stg = os.path.join(STAGING, m, rel)
        live = os.path.join(GAME, rel)
        data = open(src, "rb").read()
        want = hashlib.sha1(data).hexdigest()
        linked = os.path.exists(stg) and os.path.exists(live) and os.path.samefile(stg, live)
        if not os.path.exists(stg) or sha(stg) != want:
            if os.path.exists(stg):
                write_in_place(stg, data)          # keeps the game's hard link one file
            else:
                os.makedirs(os.path.dirname(stg), exist_ok=True)
                with open(stg, "wb") as fh:
                    fh.write(data)
            wrote += 1
            print("written    %s\\%s" % (m, rel))
        if not os.path.exists(live):
            os.makedirs(os.path.dirname(live), exist_ok=True)
            os.link(stg, live)
            print("linked     %s (new in the game)" % rel)
        elif not linked:
            # the game file is another mod's link (or a loose copy): keep the original once, then link ours
            keep = os.path.join(BACKUPS, "ngo original " + rel.replace(os.sep, "_"))
            if sha(live) != want and not os.path.exists(keep):
                os.makedirs(BACKUPS, exist_ok=True)
                shutil.copy2(live, keep)
            os.remove(live)
            os.link(stg, live)
            relinked += 1
            print("relinked   %s (the game had %s; now %s's)" % (rel, "the same bytes" if not os.path.exists(keep) else "another file, kept in " + keep, m))
        if not (sha(stg) == sha(live) == want and os.path.samefile(stg, live)):
            bad.append(rel)
    # staging files that belong to no module (a file deleted or moved in the source): reported, not deleted
    known = {(m, os.path.normcase(r)) for m, r in all_files()}
    stray = []
    for m in modules():
        base = os.path.join(STAGING, m)
        for dp, _, fs in os.walk(base):
            for f in fs:
                rel = os.path.relpath(os.path.join(dp, f), base)
                if not f.startswith(MARKERS) and (m, os.path.normcase(rel)) not in known:
                    stray.append("%s\\%s" % (m, rel))
    print("deploy: %d files checked, %d written, %d relinked; %s" % (len(items), wrote, relinked,
          "source / staging / game all equal and linked" if not bad else "MISMATCH: " + ", ".join(bad)))
    for s in stray:
        print("  in staging but in no module (delete it in Vortex's staging folder if it is gone for good): " + s)
    if not lua_only:
        with open(os.path.join(TOOLS, "last_deploy.txt"), "w", encoding="utf-8") as f:
            f.write(time.strftime("%Y-%m-%d %H:%M:%S") + "\n")
    return 0 if not bad else 1


# ------------------------------------------------------------------------------------------------ tests
def union():
    """the old package's layout rebuilt from all modules (except Sandevistan): the Lua tests read their files from it"""
    u = os.path.join(ROOT, "_union")
    shutil.rmtree(u, ignore_errors=True)
    for m, rel in all_files():
        if m == "NGO - Sandevistan":
            continue
        out = os.path.join(u, rel)
        os.makedirs(os.path.dirname(out), exist_ok=True)
        shutil.copy2(os.path.join(MODS, m, rel), out)
    return u


RETIRED_TESTS = {"test_enemy_implants.lua"}   # Combat Evolved patch: that branch is dropped


def cmd_test():
    u = union()
    env = dict(os.environ, LF_PKG=u)
    ps32 = r"C:\Windows\SysWOW64\WindowsPowerShell\v1.0\powershell.exe"
    results = []
    for t in sorted(f for f in os.listdir(TOOLS) if f.startswith("test_") and f.endswith(".lua") and f not in RETIRED_TESTS):
        tmp = tempfile.mkdtemp(prefix="ngo_test_")
        r = subprocess.run([ps32, "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", os.path.join(TOOLS, "luarun32.ps1"),
                            os.path.join(TOOLS, t)], cwd=tmp, capture_output=True, text=True, errors="replace", env=env)
        out = (r.stdout or "") + (r.stderr or "")
        shutil.rmtree(tmp, ignore_errors=True)
        line = next((l for l in reversed(out.splitlines()) if ("passed" in l and "failed" in l) or l.strip() == "ALL PASSED"), None)
        ok = line is not None and (" 0 failed" in line or line.strip() == "ALL PASSED") and r.returncode == 0
        results.append((t, ok, line or "no summary line - " + (out.strip().splitlines() or ["no output"])[-1]))
        if not ok:
            print("\n".join(l for l in out.splitlines() if "FAIL" in l)[:3000])
    r = subprocess.run(["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", os.path.join(TOOLS, "run_tests.ps1")],
                       capture_output=True, text=True, errors="replace", env=env)
    out = (r.stdout or "") + (r.stderr or "")
    results.append(("run_tests.ps1 (HUD)", "ALL PASSED" in out, (out.strip().splitlines() or ["no output"])[-1]))
    for t, ok, line in results:
        print("%-4s %-34s %s" % ("ok" if ok else "FAIL", t, line))
    allok = all(ok for _, ok, _ in results)
    print("ALL TESTS PASSED" if allok else "TESTS FAILED")
    return 0 if allok else 1


# ------------------------------------------------------------------------------------------------ verify / zip
def cmd_verify():
    sys.path.insert(0, TOOLS)
    import migration_baseline
    migration_baseline.compare()
    return 0


def zip_module(m, out_dir):
    import zipfile
    os.makedirs(out_dir, exist_ok=True)
    zpath = os.path.join(out_dir, m + ".zip")
    tmp = zpath + ".new"
    base = os.path.join(MODS, m)
    with zipfile.ZipFile(tmp, "w", zipfile.ZIP_DEFLATED) as z:
        for rel in files(m):
            z.write(os.path.join(base, rel), rel.replace(os.sep, "/"))
    with zipfile.ZipFile(tmp) as z:
        for info in z.infolist():
            if hashlib.sha1(z.read(info)).hexdigest() != sha(os.path.join(base, info.filename)):
                os.remove(tmp)
                sys.exit("zip does not match its folder: " + zpath)
        if m != PERSONAL:
            bad = [i.filename for i in z.infolist() if "LocalFixes_Personal" in i.filename]
            if bad:
                os.remove(tmp)
                sys.exit("a personal file in a public zip: %s" % bad)
    os.replace(tmp, zpath)
    return zpath


def cmd_zip():
    all_files()
    want = sys.argv[2:] or modules()
    rel = os.path.join(ROOT, "NGO release")
    for m in want:
        if m not in modules():
            sys.exit("no such module: " + m)
        where = "local" if m == PERSONAL else ("held - ask the author first" if m in HELD else "upload")
        print("zip  %s" % zip_module(m, os.path.join(rel, where)))
    return 0


if __name__ == "__main__":
    cmds = {"check": cmd_check, "deploy": cmd_deploy, "test": cmd_test, "verify": cmd_verify, "zip": cmd_zip}
    if len(sys.argv) < 2 or sys.argv[1] not in cmds:
        print(__doc__)
        sys.exit(1)
    sys.exit(cmds[sys.argv[1]]())
