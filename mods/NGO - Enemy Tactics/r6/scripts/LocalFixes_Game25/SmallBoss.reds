// Boss Fights: small bosses (2026-12-04). Part of "Local Fixes - Game 2.5 compatibility".
//
// Why: the player shot an Arasaka mantis-blade elite 30+ times without bringing it down. It fought at rank Boss
// (the boss bar: "Elite Rapid (rank Boss)"), although the game's own data has it as an ordinary faction soldier. At
// rank Boss on this install it gets HARDCORE22's boss health (x9.5 of a soldier's 100 = 950) and Enemies of NC's boss
// per-hit cap (no hit takes more than 5 % of its health: at least 20 hits, however hard each one is). The player:
// keep the real bosses (Oda, Smasher, every known boss) as they are; these "small bosses" should have about 450
// health, die to five 100-damage hits (a SOR-22) or to one good headshot.
// Which mod raises them to rank Boss was not found in the data (not Enemies of NC's list, not a yaml): so this does
// not depend on it - it looks at the enemy as it fights.
// What: once per second, every enemy fighting V (the squad look's list, Squad.reds) that is at rank Boss is judged
// once:
//   - not a person (archetype other than "humanoid": Smasher, Oda, mechs)            -> a real boss, left alone
//   - a boss in the game's own data, or a cyberpsycho (SmallBossList.reds, generated) -> left alone
//   - its record is not a generic faction soldier's (a named or quest character)     -> left alone,
//     unless it is a quest copy of a generic soldier (SmallBossList Copies(), 2026-12-13: Play It Safe's
//     q112_arasaka_agent_rifle_flashlight_officer kept the boss cap and boss health; the player: the cap is for the
//     real bosses - Oda, Smasher, the big ones - not for generated enemies)
//   - otherwise: a small boss. Its health is set to the setting (one Multiplier on its own stats, so the pool keeps
//     its share: a fresh one stays at 100 %), and the per-hit cap is taken off (the game applies it only while the
//     stat is above 0: one Additive of minus its value). Each decision is logged with the record's name.
// Settings: Settings -> Mods -> NGO - Boss Fights -> Small bosses (BossFights\init.lua hands them over every 2 s). Off, or a
// new number: our modifiers are taken back / redone on the enemies already touched.
// Left alone on purpose: Cyberbane's apex squads and Rivals (their own hit cap, cbHitCap, and their own health), Night
// City Nemesis' named nemeses - neither is at rank Boss by that mod; if one is, it is judged like any other enemy.
// Log: BossFights\boss_log.txt, "small boss: ..." / "boss kept: ...".

public class LFSmallBossTick extends DelayCallback {
    public let sys: wref<LFSmallBoss>;
    public let gen: Int32;

    public func Call() -> Void {
        if IsDefined(this.sys) {
            this.sys.Tick(this.gen);
        }
    }
}

public class LFSmallBoss extends ScriptableSystem {
    private let on: Bool;
    private let health: Float;
    private let capOff: Bool;
    private let known: array<String>;
    private let copies: array<String>;
    private let touched: array<wref<NPCPuppet>>;
    private let lines: array<String>;
    private let made: Int32;
    private let kept: Int32;
    private let gen: Int32;
    private let ready: Bool;

    public static func Get(game: GameInstance) -> ref<LFSmallBoss> {
        return GameInstance.GetScriptableSystemsContainer(game).Get(n"LFSmallBoss") as LFSmallBoss;
    }

    private func Defaults() -> Void {
        if !this.ready {
            this.ready = true;
            this.on = true;
            this.health = 450.0;
            this.capOff = true;
            this.known = LFSmallBossList.Names();
            this.copies = LFSmallBossList.Copies();
        }
    }

    private final func OnPlayerAttach(request: ref<PlayerAttachRequest>) -> Void {
        this.Defaults();
        this.gen += 1;
        ArrayClear(this.touched);
        this.Schedule();
    }

    private func Schedule() -> Void {
        let tick: ref<LFSmallBossTick> = new LFSmallBossTick();
        tick.sys = this;
        tick.gen = this.gen;
        GameInstance.GetDelaySystem(this.GetGameInstance()).DelayCallback(tick, 1.0, false);
    }

    // from BossFights\init.lua every 2 s
    public func Configure(on: Bool, health: Float, capOff: Bool) -> Void {
        this.Defaults();
        let changed: Bool = NotEquals(on, this.on) || AbsF(health - this.health) > 0.5 || NotEquals(capOff, this.capOff);
        this.on = on;
        this.health = MaxF(health, 50.0);
        this.capOff = capOff;
        if changed {
            this.Redo();
        }
    }

    // to BossFights\init.lua: the log lines since the last call (strings only), "\n" between them
    public func Take() -> String {
        let s: String = "";
        let i: Int32 = 0;
        while i < ArraySize(this.lines) {
            s += (i > 0 ? "\n" : "") + this.lines[i];
            i += 1;
        }
        ArrayClear(this.lines);
        return s;
    }

    public func Counts() -> String {
        return "small bosses set " + IntToString(this.made) + ", bosses kept " + IntToString(this.kept);
    }

    private func Say(line: String) -> Void {
        if ArraySize(this.lines) < 60 {
            ArrayPush(this.lines, line);
        }
    }

    public func Tick(gen: Int32) -> Void {
        if gen != this.gen {
            return;
        }
        this.Look();
        this.Schedule();
    }

    private func Look() -> Void {
        let game: GameInstance = this.GetGameInstance();
        let player: ref<PlayerPuppet> = GetPlayer(game);
        let breach: ref<LFBreach> = LFBreach.Get(game);
        if !IsDefined(player) || !player.IsAttached() || !IsDefined(breach) {
            return;
        }
        let i: Int32 = 0;
        while i < ArraySize(breach.alive) {
            let npc: ref<NPCPuppet> = GameInstance.FindEntityByID(game, breach.alive[i]) as NPCPuppet;
            if IsDefined(npc) && npc.IsAttached() && !npc.IsDead() && npc.m_lfSmallBoss == 0 && npc.IsBoss() {
                this.Judge(npc);
            }
            i += 1;
        }
    }

    private func Judge(npc: ref<NPCPuppet>) -> Void {
        let name: String = TDBID.ToStringDEBUG(npc.GetRecordID());
        let short: String = StrBeginsWith(name, "Character.") ? StrAfterFirst(name, "Character.") : name;
        let why: String = "";
        if LFBossRule.OwnFight(npc) {
            why = "a boss with its own fight";
        } else if ArrayContains(this.known, short) {
            why = "a boss in the game's data or a cyberpsycho";
        } else if !LFSmallBoss.Generic(short) && !ArrayContains(this.copies, short) {
            why = "a named or quest character";
        }
        if StrLen(why) > 0 {
            npc.m_lfSmallBoss = 2;
            this.kept += 1;
            this.Say("boss kept: " + short + " (" + why + ")");
            return;
        }
        npc.m_lfSmallBoss = 1;
        ArrayPush(this.touched, npc);
        this.made += 1;
        this.Apply(npc, short);
    }

    // the same rule as GENERIC in dev_tools\make_small_boss_list.py (keep the two in step): a faction soldier's record
    // ends in its body ("_ma", "_wa", "_mb" ... maybe "_elite" / "_rare"), and is not a quest's (q101_, sq011_, sts_,
    // ma_ ...) nor called a boss, a psycho or a placeholder
    public static func Generic(name: String) -> Bool {
        let s: String = StrLower(name);
        if StrContains(s, "boss") || StrContains(s, "psycho") || StrContains(s, "placeholder") || StrContains(s, "_test") {
            return false;
        }
        let prefixes: array<String> = ["sts_", "ma_", "we_", "main_", "cpo_", "ep1_", "mws_", "jpn_", "ina_", "kab_", "tutorial", "test"];
        let i: Int32 = 0;
        while i < ArraySize(prefixes) {
            if StrBeginsWith(s, prefixes[i]) {
                return false;
            }
            i += 1;
        }
        // q1.., sq0.., mq0.., nid_0.., lch_0..
        if LFSmallBoss.DigitAt(s, 1) && StrBeginsWith(s, "q") {
            return false;
        }
        if LFSmallBoss.DigitAt(s, 2) && (StrBeginsWith(s, "sq") || StrBeginsWith(s, "mq")) {
            return false;
        }
        if LFSmallBoss.DigitAt(s, 4) && (StrBeginsWith(s, "nid_") || StrBeginsWith(s, "lch_")) {
            return false;
        }
        let tails: array<String> = ["_elite", "_rare", "_officer", "_strong", "_weak"];
        i = 0;
        while i < ArraySize(tails) {
            if StrEndsWith(s, tails[i]) {
                s = StrLeft(s, StrLen(s) - StrLen(tails[i]));
                break;
            }
            i += 1;
        }
        let bodies: array<String> = ["_ma", "_wa", "_mb", "_wb", "_mm", "_mah", "_wah", "_mba", "_wba", "_ma2", "_wa2", "_mbh", "_wbh", "_fa", "_ba"];
        i = 0;
        while i < ArraySize(bodies) {
            if StrEndsWith(s, bodies[i]) {
                return true;
            }
            i += 1;
        }
        return false;
    }

    private static func DigitAt(s: String, at: Int32) -> Bool {
        if StrLen(s) <= at {
            return false;
        }
        let c: String = StrMid(s, at, 1);
        return StrLen(c) == 1 && StrContains("0123456789", c);
    }

    private func Apply(npc: ref<NPCPuppet>, short: String) -> Void {
        let stats: ref<StatsSystem> = GameInstance.GetStatsSystem(npc.GetGame());
        let id: StatsObjectID = Cast<StatsObjectID>(npc.GetEntityID());
        let before: Float = stats.GetStatValue(id, gamedataStatType.Health);
        let capBefore: Float = stats.GetStatValue(id, gamedataStatType.MaxPercentDamageTakenPerHit);
        if !this.on {
            this.Say("small boss: " + short + " - left as it is (switched off): health " + FloatToStringPrec(before, 0)
                + ", hit cap " + FloatToStringPrec(capBefore, 1) + " %");
            return;
        }
        if before > 1.0 && AbsF(before - this.health) > 1.0 {
            npc.m_lfSmallBossHealth = RPGManager.CreateStatModifier(gamedataStatType.Health, gameStatModifierType.Multiplier, this.health / before);
            stats.AddModifier(id, npc.m_lfSmallBossHealth);
        }
        if this.capOff && capBefore > 0.0 {
            npc.m_lfSmallBossCap = RPGManager.CreateStatModifier(gamedataStatType.MaxPercentDamageTakenPerHit, gameStatModifierType.Additive, -capBefore);
            stats.AddModifier(id, npc.m_lfSmallBossCap);
        }
        let after: Float = stats.GetStatValue(id, gamedataStatType.Health);
        let capAfter: Float = stats.GetStatValue(id, gamedataStatType.MaxPercentDamageTakenPerHit);
        let pool: Float = GameInstance.GetStatPoolsSystem(npc.GetGame()).GetStatPoolValue(id, gamedataStatPoolType.Health, true);
        this.Say("small boss: " + short + " - health " + FloatToStringPrec(before, 0) + " -> " + FloatToStringPrec(after, 0)
            + " (now at " + FloatToStringPrec(pool, 0) + " %), hit cap " + FloatToStringPrec(capBefore, 1) + " % -> "
            + (capAfter > 0.0 ? FloatToStringPrec(capAfter, 1) + " %" : "off"));
    }

    private func TakeBack(npc: ref<NPCPuppet>) -> Void {
        let stats: ref<StatsSystem> = GameInstance.GetStatsSystem(npc.GetGame());
        let id: StatsObjectID = Cast<StatsObjectID>(npc.GetEntityID());
        if IsDefined(npc.m_lfSmallBossHealth) {
            stats.RemoveModifier(id, npc.m_lfSmallBossHealth);
            npc.m_lfSmallBossHealth = null;
        }
        if IsDefined(npc.m_lfSmallBossCap) {
            stats.RemoveModifier(id, npc.m_lfSmallBossCap);
            npc.m_lfSmallBossCap = null;
        }
    }

    // a setting changed: the enemies already touched take the new one (or none)
    private func Redo() -> Void {
        let keep: array<wref<NPCPuppet>>;
        let i: Int32 = 0;
        while i < ArraySize(this.touched) {
            let npc: ref<NPCPuppet> = this.touched[i];
            if IsDefined(npc) && npc.IsAttached() && !npc.IsDead() {
                this.TakeBack(npc);
                this.Apply(npc, StrAfterFirst(TDBID.ToStringDEBUG(npc.GetRecordID()), "Character."));
                ArrayPush(keep, npc);
            }
            i += 1;
        }
        this.touched = keep;
    }
}

@addField(NPCPuppet)
public let m_lfSmallBoss: Int32;   // 0 not judged yet, 1 a small boss, 2 a boss kept as it is

@addField(NPCPuppet)
public let m_lfSmallBossHealth: ref<gameStatModifierData>;

@addField(NPCPuppet)
public let m_lfSmallBossCap: ref<gameStatModifierData>;
