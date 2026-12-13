// Boss Fights: the fight log (2026-12-03). Part of "Local Fixes - Game 2.5 compatibility".
//
// Why: the Boss Fights mod (CET, mods\BossFights) changes how often a boss uses its moves - for now Oda's timers
// (camo, Kerenzikov bursts, dodges, dash / charge / leap attacks, the switches between his three loops). Whether that
// reaches the fight can only be seen in play, so the fight is counted.
// What: while a boss fights V (rank Boss, hostile, in combat), its moves are counted from its own status effects:
//   camo            BaseStatusEffect.CloakedOda     (Oda's EnableCamo)
//   Sandevistan     BaseStatusEffect.Sandevistan    (SandevistanActivation)
//   bursts          BaseStatusEffect.SandevistanBuff (his "Kerenzikov" and the vanish both give this short one)
//   heals           Oda.Healing
//   loops           Oda.OdaMantisPhase / OdaSMGPhase / OdaRoamingPhase: each change of loop
//   mask            Oda.Masked gone = the mask broke (smart guns work from then on)
// Other bosses simply count 0 where they have none of these.
// BossFights\init.lua calls Look() four times a second and writes what comes back to BossFights\boss_log.txt:
// a line when the fight starts, one every 20 s, and a summary when the boss goes down or the fight ends.
// Lua only ever gets strings from here (no game objects - AGENTS.md, hard rules).
// Read only: nothing here changes the fight.

public class LFBossWatch extends ScriptableSystem {
    private let tracking: Bool;
    private let bossId: EntityID;
    private let name: String;
    private let record: String;
    private let since: Float;
    private let lastSeen: Float;
    private let nextSearch: Float;
    private let nextLine: Float;
    private let health: Float;
    private let lowest: Float;
    private let camo: Int32;
    private let sandy: Int32;
    private let burst: Int32;
    private let heals: Int32;
    private let loops: Int32;
    private let mantis: Int32;
    private let smg: Int32;
    private let roam: Int32;
    private let phase: Int32;
    private let wasCamo: Bool;
    private let wasSandy: Bool;
    private let wasBurst: Bool;
    private let wasHeal: Bool;
    private let wasMasked: Bool;
    private let maskAt: Float;
    private let lines: array<String>;

    public static func Get(game: GameInstance) -> ref<LFBossWatch> {
        return GameInstance.GetScriptableSystemsContainer(game).Get(n"LFBossWatch") as LFBossWatch;
    }

    // true = this file is compiled and loaded (BossFights reports it)
    public func Hooked() -> Bool {
        return true;
    }

    // Called by BossFights (CET) about four times a second. Returns "" or lines separated by "\n".
    public func Look() -> String {
        ArrayClear(this.lines);
        let game: GameInstance = this.GetGameInstance();
        let player: ref<PlayerPuppet> = GameInstance.GetPlayerSystem(game).GetLocalPlayerMainGameObject() as PlayerPuppet;
        if !IsDefined(player) || !player.IsAttached() {
            return "";
        }
        let now: Float = EngineTime.ToFloat(GameInstance.GetSimTime(game));
        if this.tracking && now < this.since {
            this.tracking = false;   // a save was loaded: the clock went back
        }
        if this.tracking {
            this.Follow(game, player, now);
        } else if now >= this.nextSearch || now < this.nextSearch - 5.0 {
            this.nextSearch = now + 1.0;
            this.Search(game, player, now);
        }
        let text: String = "";
        for l in this.lines {
            if StrLen(text) > 0 {
                text += "\n";
            }
            text += l;
        }
        return text;
    }

    private static func Fighting(npc: ref<NPCPuppet>, player: ref<PlayerPuppet>) -> Bool {
        return IsDefined(npc) && npc.IsAttached() && !npc.IsDead() && !ScriptedPuppet.IsDefeated(npc) && LFBossRule.OwnFight(npc) && !LFDecoy.Is(npc)
            && NPCPuppet.IsInCombat(npc) && Equals(GameObject.GetAttitudeTowards(npc, player), EAIAttitude.AIA_Hostile);
    }

    private func Search(game: GameInstance, player: ref<PlayerPuppet>, now: Float) -> Void {
        let tracker: ref<TargetTrackerComponent> = player.GetTargetTrackerComponent();
        if IsDefined(tracker) {
            let threats: array<TrackedLocation> = tracker.GetHostileThreats(false);
            for t in threats {
                let npc: ref<NPCPuppet> = t.entity as NPCPuppet;
                if LFBossWatch.Fighting(npc, player) {
                    this.Start(game, npc, now);
                    return;
                }
            }
        }
        let near: array<ref<ScriptedPuppet>> = LFCombatAwareness.NearbyHostiles(player, 60.0);
        for sp in near {
            let npc: ref<NPCPuppet> = sp as NPCPuppet;
            if LFBossWatch.Fighting(npc, player) {
                this.Start(game, npc, now);
                return;
            }
        }
    }

    private func Start(game: GameInstance, npc: ref<NPCPuppet>, now: Float) -> Void {
        this.tracking = true;
        this.bossId = npc.GetEntityID();
        this.record = TDBID.ToStringDEBUG(npc.GetRecordID());
        this.name = npc.GetDisplayName();
        if StrLen(this.name) == 0 {
            this.name = this.record;   // (first test: ChromePit's Oda came back with no display name)
        }
        this.since = now;
        this.lastSeen = now;
        this.nextLine = now + 20.0;
        this.camo = 0;
        this.sandy = 0;
        this.burst = 0;
        this.heals = 0;
        this.loops = 0;
        this.mantis = 0;
        this.smg = 0;
        this.roam = 0;
        this.phase = 0;
        this.wasCamo = false;
        this.wasSandy = false;
        this.wasBurst = false;
        this.wasHeal = false;
        this.wasMasked = StatusEffectSystem.ObjectHasStatusEffect(npc, t"Oda.Masked");
        this.maskAt = -1.0;
        this.health = this.Health(game, npc);
        this.lowest = this.health;
        let mask: String = this.wasMasked ? ", mask on" : "";
        // (2026-12-03, "how to fight longer?") what the health sliders and the damage caps came to on this one
        let stats: ref<StatsSystem> = GameInstance.GetStatsSystem(game);
        let sid: StatsObjectID = Cast<StatsObjectID>(npc.GetEntityID());
        let cap: Float = stats.GetStatValue(sid, gamedataStatType.MaxPercentDamageTakenPerHit);
        let capText: String = cap > 0.0 ? "at most " + FloatToStringPrec(cap, 1) + " % per hit" : "no cap per hit";
        ArrayPush(this.lines, "boss fight: " + this.name + " (" + this.record + ") - health " + IntToString(RoundF(this.health)) + " %" + mask
            + "; max health " + IntToString(RoundF(stats.GetStatValue(sid, gamedataStatType.Health))) + ", " + capText);
        this.Sample(npc, now);
    }

    private func Health(game: GameInstance, npc: ref<NPCPuppet>) -> Float {
        return GameInstance.GetStatPoolsSystem(game).GetStatPoolValue(Cast<StatsObjectID>(npc.GetEntityID()), gamedataStatPoolType.Health, true);
    }

    private func Follow(game: GameInstance, player: ref<PlayerPuppet>, now: Float) -> Void {
        let npc: ref<NPCPuppet> = GameInstance.FindEntityByID(game, this.bossId) as NPCPuppet;
        if IsDefined(npc) && npc.IsAttached() && (npc.IsDead() || ScriptedPuppet.IsDefeated(npc)) {
            // (first test: ChromePit's knockout of V cleared Oda at 88 % and this said "down") a boss gone with health
            // left was removed (a mod, a scene), not beaten
            this.End(now, this.health > 25.0 ? "removed while at " + IntToString(RoundF(this.health)) + " % (not beaten - a mod or a scene ended it)" : "down");
            return;
        }
        if !LFBossWatch.Fighting(npc, player) {
            if now - this.lastSeen > 10.0 {
                this.End(this.lastSeen, "ended (out of the fight or gone)");
            }
            return;
        }
        this.lastSeen = now;
        this.health = this.Health(game, npc);
        if this.health < this.lowest {
            this.lowest = this.health;
        }
        this.Sample(npc, now);
        if now >= this.nextLine {
            this.nextLine = now + 20.0;
            ArrayPush(this.lines, "boss: " + this.name +  " after " + IntToString(RoundF(now - this.since)) + " s game time - " + this.Counts());
        }
    }

    // rising edges of the status effects listed at the top
    private func Sample(npc: ref<NPCPuppet>, now: Float) -> Void {
        let c: Bool = StatusEffectSystem.ObjectHasStatusEffect(npc, t"BaseStatusEffect.CloakedOda");
        if c && !this.wasCamo {
            this.camo += 1;
        }
        this.wasCamo = c;
        let s: Bool = StatusEffectSystem.ObjectHasStatusEffect(npc, t"BaseStatusEffect.Sandevistan");
        if s && !this.wasSandy {
            this.sandy += 1;
        }
        this.wasSandy = s;
        let b: Bool = StatusEffectSystem.ObjectHasStatusEffect(npc, t"BaseStatusEffect.SandevistanBuff");
        if b && !this.wasBurst {
            this.burst += 1;
        }
        this.wasBurst = b;
        let h: Bool = StatusEffectSystem.ObjectHasStatusEffect(npc, t"Oda.Healing");
        if h && !this.wasHeal {
            this.heals += 1;
        }
        this.wasHeal = h;
        let p: Int32 = 0;
        if StatusEffectSystem.ObjectHasStatusEffect(npc, t"Oda.OdaMantisPhase") {
            p = 1;
        } else if StatusEffectSystem.ObjectHasStatusEffect(npc, t"Oda.OdaSMGPhase") {
            p = 2;
        } else if StatusEffectSystem.ObjectHasStatusEffect(npc, t"Oda.OdaRoamingPhase") {
            p = 3;
        }
        if p != 0 && p != this.phase {
            if this.phase != 0 {
                this.loops += 1;
            }
            if p == 1 {
                this.mantis += 1;
            } else if p == 2 {
                this.smg += 1;
            } else {
                this.roam += 1;
            }
            this.phase = p;
        }
        let m: Bool = StatusEffectSystem.ObjectHasStatusEffect(npc, t"Oda.Masked");
        if this.wasMasked && !m && this.maskAt < 0.0 {
            this.maskAt = now - this.since;
        }
        this.wasMasked = m;
    }

    private func Counts() -> String {
        let mask: String = "";
        if this.maskAt >= 0.0 {
            mask = ", mask broken at " + IntToString(RoundF(this.maskAt)) + " s";
        } else if this.wasMasked {
            mask = ", mask held";
        }
        return "camo " + IntToString(this.camo) + ", Sandevistan " + IntToString(this.sandy) + ", bursts " + IntToString(this.burst)
            + ", heals " + IntToString(this.heals) + ", loop changes " + IntToString(this.loops)
            + " (mantis " + IntToString(this.mantis) + " / SMG " + IntToString(this.smg) + " / roaming " + IntToString(this.roam) + ")"
            + mask + ", health " + IntToString(RoundF(this.health)) + " % (lowest " + IntToString(RoundF(this.lowest)) + " %)";
    }

    private func End(at: Float, how: String) -> Void {
        ArrayPush(this.lines, "boss fight over: " + this.name + " " + how  + " after " + IntToString(RoundF(at - this.since)) + " s game time - " + this.Counts());
        this.tracking = false;
        this.nextSearch = 0.0;
    }
}
