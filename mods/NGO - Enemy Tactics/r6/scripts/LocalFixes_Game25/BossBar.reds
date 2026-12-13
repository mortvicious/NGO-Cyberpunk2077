// System Reaper's boss health bar: the script half (2026-12-03). Part of "Local Fixes - Game 2.5 compatibility".
//
// The player: "add boss healthbar to reaper system - glitching, tiny, stylish, fancy". CombatAwareness\bossbar.lua
// draws it; this file only picks the boss and reads it, and keeps the game's own bar hidden while ours is up.
//
// Which boss: the same ones the game's bar takes - rank Boss or MaxTac, alive, hostile to V and in combat, not hidden by
// the game (Chimera.HideBossHealthBar). Enemies of NC promotes many gang leaders to rank Boss: they get the bar too, as
// in the game. First the one on the game's own bar (it follows the boss V last hit), else the one already shown, else
// the nearest from V's threat list (a boss with its own fight before the others).
// The name: as the game's own bar shows it - other mods rename bosses there (Stay Dead's nemeses, MaxTac Merc's
// psychos) - else the record's full name, its display name, the record.
// Bar() returns "" or: health % | tier (0 rank Boss, 1 boss with its own fight, 2 MaxTac) | flags | Oda's loop (0 none,
// 1 blades, 2 SMG, 3 roaming) | distance m | thresholds "a,b" | name. Flags: 1 mask, 2 camo, 4 Sandevistan, 8 burst,
// 16 heal, 32 immune (Cyber Enemies' Second Heart / Pain Editor), 64 dead, 128 down (defeated). The name is last, so a
// "|" in it does no harm. Strings only (AGENTS.md: Lua is never handed game objects).
// Hiding the game's bar: the Lua side says HideGameBar(true) with every poll; a say older than 2 s counts as no -
// if the HUD stops, the game's bar comes back at its next update.

public class LFBossBar extends ScriptableSystem {
    private let has: Bool;
    private let barId: EntityID;
    private let nextSearch: Float;
    private let gameHas: Bool;
    private let gameId: EntityID;
    private let gameName: String;
    private let hide: Bool;
    private let hideAt: Float;
    private let hidByUs: Bool;

    public static func Get(game: GameInstance) -> ref<LFBossBar> {
        return GameInstance.GetScriptableSystemsContainer(game).Get(n"LFBossBar") as LFBossBar;
    }

    // the system for the game's bar controller (null while there is no player)
    public static func Of(c: ref<BossHealthBarGameController>) -> ref<LFBossBar> {
        let p: ref<GameObject> = c.GetPlayerControlledObject();
        if !IsDefined(p) {
            return null;
        }
        return LFBossBar.Get(p.GetGame());
    }

    public func Hooked() -> Bool {
        return true;
    }

    private func Now() -> Float {
        return EngineTime.ToFloat(GameInstance.GetSimTime(this.GetGameInstance()));
    }

    public func HideGameBar(on: Bool) -> Void {
        this.hide = on;
        this.hideAt = this.Now();
    }

    public func GameBarHidden() -> Bool {
        if !this.hide {
            return false;
        }
        let d: Float = this.Now() - this.hideAt;
        return d >= 0.0 && d < 2.0;
    }

    // after the game's bar took a boss (RegisterToNewBoss) or changed its value: who, and the name as shown there
    public func Noted(c: ref<BossHealthBarGameController>, boss: ref<NPCPuppet>, name: String, fresh: Bool) -> Void {
        if IsDefined(boss) {
            if fresh || !this.gameHas || this.gameId != boss.GetEntityID() {
                this.gameName = "";
            }
            this.gameHas = true;
            this.gameId = boss.GetEntityID();
            if StrLen(name) > 0 {
                this.gameName = name;
            }
        }
        let root: ref<inkWidget> = c.GetRootWidget();
        if !IsDefined(root) {
            return;
        }
        if this.GameBarHidden() {
            if root.IsVisible() {
                root.SetVisible(false);
                this.hidByUs = true;
            }
        } else if this.hidByUs && IsDefined(boss) {
            root.SetVisible(true);
            this.hidByUs = false;
        }
    }

    private static func Shows(npc: ref<NPCPuppet>, player: ref<PlayerPuppet>) -> Bool {
        if !IsDefined(npc) || !npc.IsAttached() || npc.IsDead() || ScriptedPuppet.IsDefeated(npc) {
            return false;
        }
        if !npc.IsBoss() && NotEquals(npc.GetNPCRarity(), gamedataNPCRarity.MaxTac) {
            return false;
        }
        return NPCPuppet.IsInCombat(npc) && Equals(GameObject.GetAttitudeTowards(npc, player), EAIAttitude.AIA_Hostile)
            && !StatusEffectSystem.ObjectHasStatusEffect(npc, t"Chimera.HideBossHealthBar");
    }

    // Called by CombatAwareness (Lua) about five times a second while System Reaper is on screen.
    public func Bar() -> String {
        let game: GameInstance = this.GetGameInstance();
        let player: ref<PlayerPuppet> = GameInstance.GetPlayerSystem(game).GetLocalPlayerMainGameObject() as PlayerPuppet;
        if !IsDefined(player) || !player.IsAttached() {
            this.has = false;
            return "";
        }
        let npc: ref<NPCPuppet>;
        if this.has {
            npc = GameInstance.FindEntityByID(game, this.barId) as NPCPuppet;
            if IsDefined(npc) && npc.IsAttached() && (npc.IsDead() || ScriptedPuppet.IsDefeated(npc)) {
                this.has = false;   // its last line: the bar shows how it ended
                return this.Line(game, player, npc);
            }
            if !LFBossBar.Shows(npc, player) {
                this.has = false;
                npc = null;
            }
        }
        // the game's own bar went to another boss (V hit it): follow
        if this.gameHas && (!this.has || this.gameId != this.barId) {
            let g: ref<NPCPuppet> = GameInstance.FindEntityByID(game, this.gameId) as NPCPuppet;
            if LFBossBar.Shows(g, player) {
                npc = g;
                this.barId = this.gameId;
                this.has = true;
            }
        }
        let now: Float = this.Now();
        if !this.has && (now >= this.nextSearch || now < this.nextSearch - 5.0) {
            this.nextSearch = now + 0.5;
            npc = this.Search(player);
            if IsDefined(npc) {
                this.barId = npc.GetEntityID();
                this.has = true;
            }
        }
        if !this.has || !IsDefined(npc) {
            this.has = false;
            return "";
        }
        return this.Line(game, player, npc);
    }

    private func Search(player: ref<PlayerPuppet>) -> ref<NPCPuppet> {
        let tracker: ref<TargetTrackerComponent> = player.GetTargetTrackerComponent();
        if !IsDefined(tracker) {
            return null;
        }
        let best: ref<NPCPuppet>;
        let bestD: Float = 100000.0;
        let pos: Vector4 = player.GetWorldPosition();
        for t in tracker.GetHostileThreats(false) {
            let npc: ref<NPCPuppet> = t.entity as NPCPuppet;
            if LFBossBar.Shows(npc, player) && !LFDecoy.Is(npc) {
                let d: Float = Vector4.Distance(pos, npc.GetWorldPosition());
                if LFBossRule.OwnFight(npc) {
                    d -= 1000.0;   // a boss with its own fight before an Enemies of NC officer
                }
                if d < bestD {
                    bestD = d;
                    best = npc;
                }
            }
        }
        return best;
    }

    private func Name(npc: ref<NPCPuppet>) -> String {
        if this.gameHas && this.gameId == npc.GetEntityID() && StrLen(this.gameName) > 0 {
            return this.gameName;
        }
        let rec: ref<Character_Record> = TweakDBInterface.GetCharacterRecord(npc.GetRecordID());
        if IsDefined(rec) && IsNameValid(rec.FullDisplayName()) {
            let s: String = GetLocalizedText(LocKeyToString(rec.FullDisplayName()));
            if StrLen(s) > 0 && !StrBeginsWith(s, "LocKey") {
                return s;
            }
        }
        let n: String = npc.GetDisplayName();
        if StrLen(n) > 0 {
            return n;
        }
        return TDBID.ToStringDEBUG(npc.GetRecordID());
    }

    private func Line(game: GameInstance, player: ref<PlayerPuppet>, npc: ref<NPCPuppet>) -> String {
        let id: EntityID = npc.GetEntityID();
        let hp: Float = GameInstance.GetStatPoolsSystem(game).GetStatPoolValue(Cast<StatsObjectID>(id), gamedataStatPoolType.Health, true);
        let tier: Int32 = 0;
        if Equals(npc.GetNPCRarity(), gamedataNPCRarity.MaxTac) {
            tier = 2;
        } else if LFBossRule.OwnFight(npc) {
            tier = 1;
        }
        let f: Int32 = 0;
        if StatusEffectSystem.ObjectHasStatusEffect(npc, t"Oda.Masked") {
            f += 1;
        }
        if StatusEffectSystem.ObjectHasStatusEffectWithTag(npc, n"Cloak") {
            f += 2;
        }
        if StatusEffectSystem.ObjectHasStatusEffect(npc, t"BaseStatusEffect.Sandevistan") {
            f += 4;
        }
        if StatusEffectSystem.ObjectHasStatusEffect(npc, t"BaseStatusEffect.SandevistanBuff") {
            f += 8;
        }
        if StatusEffectSystem.ObjectHasStatusEffect(npc, t"Oda.Healing") {
            f += 16;
        }
        if StatusEffectSystem.ObjectHasStatusEffect(npc, t"BaseStatusEffect.CESecondHeartMainEffect")
            || StatusEffectSystem.ObjectHasStatusEffect(npc, t"BaseStatusEffect.CE_PainEditorEffect") {
            f += 32;
        }
        if npc.IsDead() {
            f += 64;
        } else if ScriptedPuppet.IsDefeated(npc) {
            f += 128;
        }
        let loop: Int32 = 0;
        if StatusEffectSystem.ObjectHasStatusEffect(npc, t"Oda.OdaMantisPhase") {
            loop = 1;
        } else if StatusEffectSystem.ObjectHasStatusEffect(npc, t"Oda.OdaSMGPhase") {
            loop = 2;
        } else if StatusEffectSystem.ObjectHasStatusEffect(npc, t"Oda.OdaRoamingPhase") {
            loop = 3;
        }
        let thr: String = "";
        let rec: ref<Character_Record> = TweakDBInterface.GetCharacterRecord(npc.GetRecordID());
        if IsDefined(rec) {
            let i: Int32 = 0;
            let n: Int32 = rec.GetBossHealthBarThresholdsCount();
            while i < n && i < 6 {
                if StrLen(thr) > 0 {
                    thr += ",";
                }
                thr += FloatToStringPrec(rec.GetBossHealthBarThresholdsItem(i), 1);
                i += 1;
            }
        }
        let d: Float = Vector4.Distance(player.GetWorldPosition(), npc.GetWorldPosition());
        return FloatToStringPrec(hp, 2) + "|" + IntToString(tier) + "|" + IntToString(f) + "|" + IntToString(loop) + "|"
            + IntToString(RoundF(d)) + "|" + thr + "|" + this.Name(npc);
    }
}

// the game's own boss bar: tell the system who is on it and its name; hidden while System Reaper's bar is up.
// (Cyber Enemies, MaxTac Merc and Stay Dead wrap these too - wraps chain.)
@wrapMethod(BossHealthBarGameController)
private func RegisterToNewBoss(boss: ref<NPCPuppet>, useSilentUpdate: Bool) -> Void {
    wrappedMethod(boss, useSilentUpdate);
    let sys: ref<LFBossBar> = LFBossBar.Of(this);
    if IsDefined(sys) {
        sys.Noted(this, boss, inkTextRef.GetText(this.m_bossName), true);
    }
}

@wrapMethod(BossHealthBarGameController)
private func ShowBossHealthBar(puppet: ref<NPCPuppet>, useSilentUpdate: Bool) -> Void {
    wrappedMethod(puppet, useSilentUpdate);
    let sys: ref<LFBossBar> = LFBossBar.Of(this);
    if IsDefined(sys) {
        sys.Noted(this, this.m_boss, inkTextRef.GetText(this.m_bossName), false);
    }
}

@wrapMethod(BossHealthBarGameController)
public final func UpdateHealthValue(newValue: Float, opt silent: Bool) -> Void {
    wrappedMethod(newValue, silent);
    let sys: ref<LFBossBar> = LFBossBar.Of(this);
    if IsDefined(sys) {
        sys.Noted(this, this.m_boss, inkTextRef.GetText(this.m_bossName), false);
    }
}
