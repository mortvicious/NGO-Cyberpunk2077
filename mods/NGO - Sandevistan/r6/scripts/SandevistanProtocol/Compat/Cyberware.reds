// Compatibility: mods that own V's cyberware button or her time while the Sandevistan runs (2026-12-09).
//
// CyberwareEx replaces PlayerPuppet.ActivateIconicCyberware (it picks Sandevistan, Berserk or Overclock) and its scan
// mode rewrites V's `sandevistan` time on exit (CyberwareEx.Global.reds:586-600). Overdrive's activation must be a
// wrap of that method (a wrap stacks on its replace), and its tick re-applies V's time, which undoes the scan exit.
// Restricted Hardware (no module) starts its own slows only when SandevistanPlayerBuff is not on V - Overdrive keeps
// that tag - and its Deadeye end wipes V's individual time; the tick puts ours back.
// ChipwareExpansion: its Flash Step dodge spends 10 of the game's Sandevistan charge and its neural capacity may
// refuse a start; the core turns charge spent by another mod into Overdrive and honours a refused start. Its perk
// screen REPLACES NewPerksScreenLogicController.OnNewPerkBought / OnNewPerkUnlocked: our tree must never replace them.
// CyberGhost (redscript has no module; its Lua reuses the `sandevistan` reason for Phantom Protocol): while
// Overdrive runs, our tick wins.
// Sandevistan Addons (module David.UI): ghosts and music hang off the game's Sandevistan state, which Overdrive
// rides; nothing to do. Its "reset Sandevistan" refill is harmless - Overdrive has no charge to refill.
module SandevistanProtocol

@if(ModuleExists("CyberwareEx"))
public abstract class SPCompatCyberwareEx {
    public static func Present() -> Bool {
        return true;
    }
}

@if(!ModuleExists("CyberwareEx"))
public abstract class SPCompatCyberwareEx {
    public static func Present() -> Bool {
        return false;
    }
}

public abstract class SPCompatRestrictedHardware {
    public static func Present() -> Bool {
        return SPReflect.HasClass(n"BCW_OS");
    }
}

@if(ModuleExists("ChipwareExpansion.System"))
public abstract class SPCompatChipware {
    public static func Present() -> Bool {
        return true;
    }
}

@if(!ModuleExists("ChipwareExpansion.System"))
public abstract class SPCompatChipware {
    public static func Present() -> Bool {
        return false;
    }
}

public abstract class SPCompatCyberGhost {
    public static func Present() -> Bool {
        return SPReflect.HasClass(n"CGNHPuppetInputGate");
    }
}

@if(ModuleExists("David.UI"))
public abstract class SPCompatSandevistanAddons {
    public static func Present() -> Bool {
        return true;
    }
}

@if(!ModuleExists("David.UI"))
public abstract class SPCompatSandevistanAddons {
    public static func Present() -> Bool {
        return false;
    }
}
