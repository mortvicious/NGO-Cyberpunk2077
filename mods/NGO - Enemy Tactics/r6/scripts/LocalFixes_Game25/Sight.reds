// Sight log (2026-12-02). Part of "Local Fixes - Game 2.5 compatibility". Writes only - changes nothing in play.
//
// Why: the planned module W (enemy sight by daylight, weather and light) needs two answers from play first:
//   1. Does a changed sight shape reach an enemy that keeps its state? (The research says enemies copy a preset's
//      shapes when it is applied; Enemy Vision and the bridge change the records while enemies live.)
//      -> the status line's "sight sample": one fighter's live shapes next to what the records say now. A
//         difference ("STALE") means the enemy still sees with the values of when its preset was applied.
//   2. Does the game already make enemies slower to spot V at night (its "DayNight_MultCurve")?
//      -> a "spotted" line each time an enemy goes from first noticing V to fighting her: how long that took,
//         how far, and the conditions (game time, weather, rain, indoors, V's visibility). Compare day and night.
// Also every status line ends with the conditions.
// Cost: once a second, up to 10 hostile characters within 50 m are asked for their detection of V.

public abstract class LFSight {
    // "14:05, 24h_weather_rain, rain 0.62, outdoors"
    public static func Conditions(game: GameInstance, player: ref<PlayerPuppet>) -> String {
        let t: GameTime = GameInstance.GetTimeSystem(game).GetGameTime();
        let h: Int32 = GameTime.Hours(t);
        let m: Int32 = GameTime.Minutes(t);
        let hh: String = h < 10 ? "0" + IntToString(h) : IntToString(h);
        let mm: String = m < 10 ? "0" + IntToString(m) : IntToString(m);
        let rain: Float = GameInstance.GetWeatherSystem(game).GetRainIntensity();
        let inside: Bool = IsDefined(player) && player.IsAttached() && IsEntityInInteriorArea(player);
        return hh + ":" + mm + ", " + LFWeatherName(game) + ", rain " + FloatToStringPrec(rain, 2) + (inside ? ", indoors" : ", outdoors");
    }

    private static func Visibility(player: ref<PlayerPuppet>) -> String {
        let v: Float = GameInstance.GetStatsSystem(player.GetGame()).GetStatValue(Cast<StatsObjectID>(player.GetEntityID()), gamedataStatType.Visibility);
        return FloatToStringPrec(v, 2);
    }

    // one counted fighter's live sight shapes against the records as they are now
    public static func Sample(sys: ref<LFBreach>, player: ref<PlayerPuppet>) -> String {
        let game: GameInstance = player.GetGame();
        for id in sys.alive {
            let npc: ref<ScriptedPuppet> = GameInstance.FindEntityByID(game, id) as ScriptedPuppet;
            if IsDefined(npc) && npc.IsAttached() && !npc.IsDead() {
                let sense: ref<SenseComponent> = npc.GetSensesComponent();
                if IsDefined(sense) {
                    let text: String = " | sight sample: " + TDBID.ToStringDEBUG(sense.GetCurrentPreset()) + ":";
                    let stale: Int32 = 0;
                    let shapes: array<ref<ISenseShape>> = sense.GetSenseShapes();
                    let n: Int32 = 0;
                    for s in shapes {
                        let ar: ref<SenseAngleRange> = s as SenseAngleRange;
                        if IsDefined(ar) && n < 4 {
                            n += 1;
                            text += " " + FloatToStringPrec(ar.angle, 0) + "/" + FloatToStringPrec(ar.range, 1);
                            let rec: String = LFShapeRecord(s);
                            if NotEquals(rec, "") {
                                let ra: Float = TweakDBInterface.GetFloat(TDBID.Create(rec + ".angle"), -1.0);
                                let rr: Float = TweakDBInterface.GetFloat(TDBID.Create(rec + ".range"), -1.0);
                                if ra >= 0.0 && (AbsF(ra - ar.angle) > 1.0 || AbsF(rr - ar.range) > 0.5) {
                                    stale += 1;
                                    text += " (record now " + FloatToStringPrec(ra, 0) + "/" + FloatToStringPrec(rr, 1) + ")";
                                }
                            }
                        }
                    }
                    return text + (stale > 0 ? " - STALE " + IntToString(stale) : " - matches the records");
                }
            }
        }
        return "";
    }

    // once a second: who has noticed V, and how long until they fight her
    public static func Watch(sys: ref<LFBreach>, player: ref<PlayerPuppet>, now: Float) -> Void {
        let around: array<ref<ScriptedPuppet>> = LFCombatAwareness.NearbyHostiles(player, 50.0);
        let pid: EntityID = player.GetEntityID();
        let looked: Int32 = 0;
        for sp in around {
            let npc: ref<NPCPuppet> = sp as NPCPuppet;
            if IsDefined(npc) && npc.IsAttached() && !npc.IsDead() && npc.IsHumanoid() && looked < 10 {
                looked += 1;
                let sense: ref<SenseComponent> = npc.GetSensesComponent();
                if IsDefined(sense) {
                    let d: Float = sense.GetDetection(pid);
                    let fighting: Bool = NPCPuppet.IsInCombat(npc);
                    if d > npc.m_lfPeakDetection {
                        npc.m_lfPeakDetection = d;
                    }
                    if !fighting && d > 0.0 && npc.m_lfNoticeAt <= 0.0 {
                        npc.m_lfNoticeAt = now;
                        npc.m_lfNoticeDist = Vector4.Distance(npc.GetWorldPosition(), player.GetWorldPosition());
                    } else if !fighting && d <= 0.0 {
                        npc.m_lfNoticeAt = 0.0;   // lost her again before fighting
                        npc.m_lfPeakDetection = 0.0;
                    } else if fighting && npc.m_lfNoticeAt > 0.0 && !npc.m_lfSpotLogged {
                        npc.m_lfSpotLogged = true;
                        if now >= sys.lfSpotNext && sys.lfSpots < 60 {
                            sys.lfSpotNext = now + 2.0;
                            sys.lfSpots += 1;
                            sys.Event("sight: spotted after " + FloatToStringPrec(now - npc.m_lfNoticeAt, 1) + " s from first notice, at "
                                + FloatToStringPrec(npc.m_lfNoticeDist, 0) + " m (now " + FloatToStringPrec(Vector4.Distance(npc.GetWorldPosition(), player.GetWorldPosition()), 0)
                                + " m), peak detection " + FloatToStringPrec(npc.m_lfPeakDetection, 2) + ", " + LFSight.Conditions(player.GetGame(), player)
                                + ", V visibility " + LFSight.Visibility(player) + ", preset " + TDBID.ToStringDEBUG(sense.GetCurrentPreset()));
                        }
                    }
                }
            }
        }
    }
}

@addField(NPCPuppet)
public let m_lfNoticeAt: Float;

@addField(NPCPuppet)
public let m_lfNoticeDist: Float;

@addField(NPCPuppet)
public let m_lfPeakDetection: Float;

@addField(NPCPuppet)
public let m_lfSpotLogged: Bool;

@addField(LFBreach)
public let lfSpotNext: Float;

@addField(LFBreach)
public let lfSpots: Int32;

// ---------------------------------------------------------------- Codeware: the weather's name, a shape's record
@if(ModuleExists("Codeware"))
public static func LFWeatherName(game: GameInstance) -> String {
    let st: ref<worldWeatherState> = GameInstance.GetWeatherSystem(game).GetWeatherState();
    if !IsDefined(st) {
        return "weather ?";
    }
    return NameToString(st.name);
}

@if(ModuleExists("Codeware"))
public static func LFShapeRecord(s: ref<ISenseShape>) -> String {
    return TDBID.ToStringDEBUG(s.id);
}

@if(!ModuleExists("Codeware"))
public static func LFWeatherName(game: GameInstance) -> String {
    return "weather unknown (no Codeware)";
}

@if(!ModuleExists("Codeware"))
public static func LFShapeRecord(s: ref<ISenseShape>) -> String {
    return "";
}
