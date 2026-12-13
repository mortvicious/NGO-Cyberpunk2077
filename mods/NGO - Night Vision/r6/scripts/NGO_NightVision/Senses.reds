// NGO - Night Vision: what the optics hear and feel - the echo mode's sounds, shots and hits on V (2026-12-13).
//
// ECHO, what is measurable:
//  * Sounds the game turns into AI stimuli through StimBroadcasterComponent's scripted TriggerSingleBroadcast /
//    AddActiveStimuli (wrapped here; Much Better AI wraps them too - wraps chain): enemy gunshots (every round from a
//    weapon, weapon.script), silenced shots, explosions, alarms, screams, combat calls and whistles, landings, doors,
//    vehicle horns, distractions. Each gives its source and its position.
//  * Footsteps of other people are NOT reported by the game to scripts (only V's own); echo works them out from how
//    fast each person near V moves (gamePuppet.GetVelocity): a step every 0.5 s walking, 0.3 s running.
//  * Voices: only the calls that are stimuli (combat calls, whistles, reprimands) - ordinary talk is not measurable.
// SHOT / HIT for the overlay's edge warnings: TargetShootComponent.HandleBeingShot on V (every enemy round aimed at
// her, misses too) and ScriptedPuppet.OnDamageReceived on V. Hostile gunshots within hearing range count as SHOT too.
module NGONightVision

@addField(ScriptedPuppet) public let m_ngonvStepAt: Float;

public class NGONVSound {
    public let id: String;
    public let kind: String;
    public let pos: Vector4;
    public let at: Float;
    public let loud: Float;
    public let sent: Bool;     // handed to Events() as a SOUND line
}

public class NGONVEcho {
    public let sounds: array<ref<NGONVSound>>;

    public func Reset() -> Void {
        ArrayClear(this.sounds);
    }

    public static func Kind(t: gamedataStimType) -> String {
        switch t {
            case gamedataStimType.Gunshot: return "GUNFIRE";
            case gamedataStimType.SilencedGunshot: return "SILENCED";
            case gamedataStimType.Explosion: return "BLAST";
            case gamedataStimType.DeviceExplosion: return "BLAST";
            case gamedataStimType.GrenadeLanded: return "GRENADE";
            case gamedataStimType.Alarm: return "ALARM";
            case gamedataStimType.SilentAlarm: return "ALARM";
            case gamedataStimType.CarAlarm: return "ALARM";
            case gamedataStimType.Scream: return "SCREAM";
            case gamedataStimType.Terror: return "SCREAM";
            case gamedataStimType.Dying: return "SCREAM";
            case gamedataStimType.CombatCall: return "VOICE";
            case gamedataStimType.Call: return "VOICE";
            case gamedataStimType.CombatWhistle: return "VOICE";
            case gamedataStimType.Whistle: return "VOICE";
            case gamedataStimType.Reprimand: return "VOICE";
            case gamedataStimType.ReprimandFinalWarning: return "VOICE";
            case gamedataStimType.Provoke: return "VOICE";
            case gamedataStimType.FootStepRegular: return "STEPS";
            case gamedataStimType.FootStepSprint: return "STEPS";
            case gamedataStimType.LandingRegular: return "STEPS";
            case gamedataStimType.LandingHard: return "IMPACT";
            case gamedataStimType.LandingVeryHard: return "IMPACT";
            case gamedataStimType.MeleeHit: return "IMPACT";
            case gamedataStimType.CombatHit: return "IMPACT";
            case gamedataStimType.OpeningDoor: return "DOOR";
            case gamedataStimType.VehicleHorn: return "ENGINE";
            case gamedataStimType.VehicleHit: return "IMPACT";
            case gamedataStimType.SoundDistraction: return "NOISE";
            case gamedataStimType.Distract: return "NOISE";
            case gamedataStimType.ProjectileDistraction: return "NOISE";
        }
        return "";
    }

    public static func Loud(kind: String) -> Float {
        if Equals(kind, "BLAST") || Equals(kind, "GRENADE") { return 1.0; }
        if Equals(kind, "GUNFIRE") || Equals(kind, "ALARM") { return 0.85; }
        if Equals(kind, "SCREAM") || Equals(kind, "ENGINE") { return 0.7; }
        if Equals(kind, "VOICE") || Equals(kind, "IMPACT") { return 0.55; }
        if Equals(kind, "SILENCED") || Equals(kind, "DOOR") || Equals(kind, "NOISE") { return 0.4; }
        return 0.25;
    }

    public func Add(id: String, kind: String, pos: Vector4, now: Float, loud: Float) -> Void {
        let s: ref<NGONVSound> = new NGONVSound();
        s.id = id;
        s.kind = kind;
        s.pos = pos;
        s.at = now;
        s.loud = loud;
        ArrayPush(this.sounds, s);
        while ArraySize(this.sounds) > 48 {
            ArrayErase(this.sounds, 0);
        }
    }

    public func Forget(now: Float, keep: Float) -> Void {
        let i: Int32 = ArraySize(this.sounds) - 1;
        while i >= 0 {
            if now - this.sounds[i].at > keep {
                ArrayErase(this.sounds, i);
            }
            i -= 1;
        }
    }

    // footsteps worked out from movement (4 times a second while echo runs)
    public func Steps(player: ref<PlayerPuppet>, range: Float, now: Float) -> Void {
        let query: TargetSearchQuery;
        query.testedSet = TargetingSet.Complete;
        query.searchFilter = TSF_NPC();
        query.maxDistance = range;
        query.filterObjectByDistance = true;
        query.includeSecondaryTargets = false;
        query.ignoreInstigator = true;
        let parts: array<TS_TargetPartInfo>;
        GameInstance.GetTargetingSystem(player.GetGame()).GetTargetParts(player, query, parts);
        let seen: array<EntityID>;
        let i: Int32 = 0;
        while i < ArraySize(parts) && ArraySize(seen) < 40 {
            let comp: ref<TargetingComponent> = TS_TargetPartInfo.GetComponent(parts[i]);
            i += 1;
            if IsDefined(comp) {
                let npc: ref<ScriptedPuppet> = comp.GetEntity() as ScriptedPuppet;
                if !(!IsDefined(npc) || !npc.IsAttached() || npc.IsDead() || ArrayContains(seen, npc.GetEntityID())) {
                    ArrayPush(seen, npc.GetEntityID());
                    let v: Vector4 = npc.GetVelocity();
                    let speed: Float = SqrtF(v.X * v.X + v.Y * v.Y);
                    if !(speed < 0.8) {
                        let gap: Float = speed > 4.0 ? 0.3 : 0.5;
                        if !(now - npc.m_ngonvStepAt < gap) {
                            npc.m_ngonvStepAt = now;
                            let machine: Bool = NGONVOptics.IsMachine(npc);
                            this.Add(NGONVOptics.Id(npc.GetEntityID()), machine ? "ENGINE" : "STEPS", npc.GetWorldPosition(), now, ClampF(speed / 7.0, 0.15, 0.6));
                        }
                    }
                }
            }
        }
    }

    // echo's sources as Targets() lines (the newest sound per source): id|S|x|y|dist|0|I|KIND|bearing||snd=KIND;lvl=L;age=A
    public func TargetLines(player: ref<PlayerPuppet>, s: ref<NGONVSettings>, optics: ref<NGONVOptics>, now: Float) -> String {
        if !IsDefined(player) || ArraySize(this.sounds) == 0 {
            return "";
        }
        let cam: ref<CameraSystem> = GameInstance.GetCameraSystem(player.GetGame());
        if !IsDefined(cam) {
            return "";
        }
        let from: Vector4 = NGONVOptics.CamPos(cam, player);
        let here: Vector4 = player.GetWorldPosition();
        let own: Bool = Equals(s.ngoNVProjection, NGONVProjection.OwnMath);
        let done: array<String>;
        let out: String = "";
        let i: Int32 = ArraySize(this.sounds) - 1;
        while i >= 0 {
            let snd: ref<NGONVSound> = this.sounds[i];
            i -= 1;
            if !ArrayContains(done, snd.id) {
                ArrayPush(done, snd.id);
                let sp: Vector4 = optics.Project(cam, from, snd.pos, own);
                let line: String = snd.id + "|S|" + FloatToStringPrec(sp.X, 4) + "|" + FloatToStringPrec(sp.Y, 4) + "|" + FloatToStringPrec(Vector4.Distance(here, snd.pos), 1)
                    + "|0|I|" + snd.kind + "|" + FloatToStringPrec(NGONVOptics.Bearing(cam, from, snd.pos), 1) + "||snd=" + snd.kind
                    + ";lvl=" + FloatToStringPrec(snd.loud, 2) + ";age=" + FloatToStringPrec(now - snd.at, 2);
                out = StrLen(out) > 0 ? out + "\n" + line : line;
            }
        }
        return out;
    }

    // id|kind|bearing|dist|age|loud|x|y
    public func Lines(player: ref<PlayerPuppet>, s: ref<NGONVSettings>, optics: ref<NGONVOptics>, now: Float) -> String {
        if !IsDefined(player) || ArraySize(this.sounds) == 0 {
            return "";
        }
        let cam: ref<CameraSystem> = GameInstance.GetCameraSystem(player.GetGame());
        if !IsDefined(cam) {
            return "";
        }
        let from: Vector4 = NGONVOptics.CamPos(cam, player);
        let here: Vector4 = player.GetWorldPosition();
        let own: Bool = Equals(s.ngoNVProjection, NGONVProjection.OwnMath);
        let out: String = "";
        for snd in this.sounds {
            let sp: Vector4 = optics.Project(cam, from, snd.pos, own);
            let line: String = snd.id + "|" + snd.kind + "|" + FloatToStringPrec(NGONVOptics.Bearing(cam, from, snd.pos), 1)
                + "|" + FloatToStringPrec(Vector4.Distance(here, snd.pos), 1) + "|" + FloatToStringPrec(now - snd.at, 2)
                + "|" + FloatToStringPrec(snd.loud, 2) + "|" + FloatToStringPrec(sp.X, 4) + "|" + FloatToStringPrec(sp.Y, 4);
            out = StrLen(out) > 0 ? out + "\n" + line : line;
        }
        return out;
    }
}

// ---------------------------------------------------------------------------------------------------- hooks
public abstract class NGONVHooks {
    public static func Now(game: GameInstance) -> Float {
        return EngineTime.ToFloat(GameInstance.GetEngineTime(game));
    }

    public static func Stim(comp: ref<StimBroadcasterComponent>, t: gamedataStimType) -> Void {
        // most stimuli are of no interest: out before anything is asked (this runs for every stimulus in the game)
        if StrLen(NGONVEcho.Kind(t)) == 0 {
            return;
        }
        let owner: ref<GameObject> = comp.GetOwner();
        if !IsDefined(owner) || !owner.IsAttached() {
            return;
        }
        let game: GameInstance = owner.GetGame();
        if Equals(t, gamedataStimType.Gunshot) || Equals(t, gamedataStimType.SilencedGunshot) {
            let p: ref<ScriptedPuppet> = owner as ScriptedPuppet;
            if IsDefined(p) && !p.IsPlayer() {
                p.m_ngonvShotAt = NGONVHooks.Now(game);
            }
        }
        let sys: ref<NGONVSystem> = NGONVSystem.Get(game);
        if IsDefined(sys) && sys.Listening() {
            sys.Heard(owner, t);
        }
    }
}

@wrapMethod(StimBroadcasterComponent)
public final func TriggerSingleBroadcast(contextOwner: wref<GameObject>, gdStimType: gamedataStimType, opt radius: Float, opt investigateData: stimInvestigateData, opt propagationChange: Bool) -> Void {
    wrappedMethod(contextOwner, gdStimType, radius, investigateData, propagationChange);
    NGONVHooks.Stim(this, gdStimType);
}

@wrapMethod(StimBroadcasterComponent)
public final func AddActiveStimuli(contextOwner: wref<GameObject>, gdStimType: gamedataStimType, opt lifetime: Float, opt radius: Float, opt investigateData: stimInvestigateData, opt propagationChange: Bool, opt shouldOverride: Bool) -> Void {
    wrappedMethod(contextOwner, gdStimType, lifetime, radius, investigateData, propagationChange, shouldOverride);
    NGONVHooks.Stim(this, gdStimType);
}

@wrapMethod(TargetShootComponent)
public func HandleBeingShot(weaponOwner: wref<GameObject>, weapon: wref<WeaponObject>, shootAtPoint: Vector4, maxSpread: Float, coefficientMultiplier: Float, out miss: Bool) -> Vector4 {
    let result: Vector4 = wrappedMethod(weaponOwner, weapon, shootAtPoint, maxSpread, coefficientMultiplier, miss);
    let me: ref<PlayerPuppet> = this.GetEntity() as PlayerPuppet;
    if IsDefined(me) && IsDefined(weaponOwner) {
        let sys: ref<NGONVSystem> = NGONVSystem.Get(me.GetGame());
        if IsDefined(sys) && sys.Listening() {
            sys.ShotAtV(weaponOwner, !miss);
        }
    }
    return result;
}

@wrapMethod(ScriptedPuppet)
protected cb func OnDamageReceived(evt: ref<gameDamageReceivedEvent>) -> Bool {
    let r: Bool = wrappedMethod(evt);
    if this.IsPlayer() && IsDefined(evt) && evt.totalDamageReceived > 0.0 && IsDefined(evt.hitEvent) && IsDefined(evt.hitEvent.attackData) {
        let from: ref<GameObject> = evt.hitEvent.attackData.GetInstigator();
        let sys: ref<NGONVSystem> = NGONVSystem.Get(this.GetGame());
        if IsDefined(from) && !from.IsPlayer() && IsDefined(sys) && sys.Listening() {
            sys.HitV(from);
        }
    }
    return r;
}
