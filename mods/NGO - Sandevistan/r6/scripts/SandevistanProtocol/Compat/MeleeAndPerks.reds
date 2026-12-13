// Compatibility: quick melee (Closing Distance) and the perk screen (2026-12-09).
//
// Quick melee is wrapped by Running Man (keeps a sprint going), Auto Lower Stances, Takedown System (blocks it during
// its takedowns, no module) and Expanded Dual Wielding (its machete, no module). Closing Distance must be a WRAP of the
// game's QuickMeleeEvents.OnEnter and lunge only when the chain let quick melee start: their refusals stand.
// Perk screen: Perk Addition Framework (TweakXL perk records + enum entries) and Custom Perk Framework (the separate
// tree window Merc Protocol and DeadShot use, our fallback) are what the tree can build on. Merc Protocol and Stealth
// Runner add to the game's spent perk points; the tree spends its own Insight points and does not touch them.
module SandevistanProtocol

@if(ModuleExists("RunningMan"))
public abstract class SPCompatRunningMan {
    public static func Present() -> Bool {
        return true;
    }
}

@if(!ModuleExists("RunningMan"))
public abstract class SPCompatRunningMan {
    public static func Present() -> Bool {
        return false;
    }
}

@if(ModuleExists("AutoLowerStances"))
public abstract class SPCompatAutoLower {
    public static func Present() -> Bool {
        return true;
    }
}

@if(!ModuleExists("AutoLowerStances"))
public abstract class SPCompatAutoLower {
    public static func Present() -> Bool {
        return false;
    }
}

public abstract class SPCompatTakedowns {
    public static func Present() -> Bool {
        return SPReflect.HasClass(n"XnTkSystem");
    }
}

public abstract class SPCompatDualWield {
    public static func Present() -> Bool {
        return SPReflect.HasClass(n"EDWBinding");
    }
}

@if(ModuleExists("PerkAdditionFramework.Logging"))
public abstract class SPCompatPerkAddition {
    public static func Present() -> Bool {
        return true;
    }
}

@if(!ModuleExists("PerkAdditionFramework.Logging"))
public abstract class SPCompatPerkAddition {
    public static func Present() -> Bool {
        return false;
    }
}

@if(ModuleExists("CustomPerkFramework"))
public abstract class SPCompatCustomPerks {
    public static func Present() -> Bool {
        return true;
    }
}

@if(!ModuleExists("CustomPerkFramework"))
public abstract class SPCompatCustomPerks {
    public static func Present() -> Bool {
        return false;
    }
}
