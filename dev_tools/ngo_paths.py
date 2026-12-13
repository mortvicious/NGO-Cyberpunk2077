"""Where the module sources are (2026-12-13): one folder per module under mods\\NGO - <name>\\.

    from ngo_paths import ROOT, MODS, module
    OUT = os.path.join(module("NGO - Enemy Tactics"), "r6", "scripts", ...)
"""
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MODS = os.path.join(ROOT, "mods")


def module(name):
    """The source folder of one module; raises if it is not there (a typo must not create a new folder)."""
    path = os.path.join(MODS, name)
    if not os.path.isdir(path):
        raise FileNotFoundError("module folder not found: " + path)
    return path
