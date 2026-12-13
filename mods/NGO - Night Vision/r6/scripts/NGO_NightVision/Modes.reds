// NGO - Night Vision: the vision modes, one table (2026-12-13).
// Ids are stable numbers the overlay and saved state rely on: 0 normal, 1 night, 2 thermal, 3 fusion, 4 chrome scan,
// 5 net view, 6 echo, 7 deep scan. A new mode appends an id, a row in NGONVModes.Build, its settings (in the cycle,
// drain) and, if it reports something new, a sense in Optics.reds.
module NGONightVision

public class NGONVMode {
    public let id: Int32;
    public let key: String;        // short name for the overlay and the log
    public let name: String;       // the name shown
    public let file: String;       // its colour / look effect (Look.reds); "" = none
    public let gain: Bool;         // runs the night amplification steps under its colour
    public let cycle: Bool;        // in the key's cycle
    public let drain: Float;       // charge per second
    public let range: Float;       // how far its senses reach (m)
    public let walls: Bool;        // senses through walls (no line of sight needed)
    // what it reports in Targets()
    public let people: Bool;
    public let machines: Bool;     // drones, mechs, turrets
    public let devices: Bool;      // cameras, access points, other devices (net view)
    public let heat: Bool;         // heat readings and heat outlines
    public let chrome: Bool;       // implant signatures
    public let net: Bool;          // network links and traces
    public let echo: Bool;         // sound sources
    public let deep: Bool;         // priority + data windows
    public let outline: Int32;     // 0 none, 1 heat, 2 hostiles, 3 chrome, 4 net

    public static func Make(id: Int32, key: String, name: String, file: String) -> ref<NGONVMode> {
        let m: ref<NGONVMode> = new NGONVMode();
        m.id = id;
        m.key = key;
        m.name = name;
        m.file = file;
        return m;
    }
}

public abstract class NGONVModes {
    public static func Count() -> Int32 {
        return 8;
    }

    public static func Build(s: ref<NGONVSettings>, nightFile: String) -> array<ref<NGONVMode>> {
        let out: array<ref<NGONVMode>>;
        let m: ref<NGONVMode>;

        m = NGONVMode.Make(0, "normal", "Normal", "");
        m.cycle = true;
        ArrayPush(out, m);

        m = NGONVMode.Make(1, "night", "Night", nightFile);
        m.gain = true;
        m.cycle = s.ngoNVCycleNight;
        m.drain = s.ngoNVDrainNight;
        m.range = s.ngoNVNightRange;
        m.people = true;
        m.machines = true;
        m.outline = s.ngoNVNightOutline ? 2 : 0;
        ArrayPush(out, m);

        m = NGONVMode.Make(2, "thermal", "Thermal", "nv_thermal");
        m.cycle = s.ngoNVCycleThermal;
        m.drain = s.ngoNVDrainThermal;
        m.range = s.ngoNVThRange;
        m.people = true;
        m.machines = s.ngoNVThMachines;
        m.heat = true;
        m.outline = s.ngoNVThOutlines ? 1 : 0;
        ArrayPush(out, m);

        m = NGONVMode.Make(3, "fusion", "Fusion", "nv_fusion");
        m.gain = true;
        m.cycle = s.ngoNVCycleFusion;
        m.drain = s.ngoNVDrainFusion;
        m.range = s.ngoNVThRange;
        m.people = true;
        m.machines = s.ngoNVThMachines;
        m.heat = true;
        m.outline = s.ngoNVFusionOutlines ? 1 : 0;
        ArrayPush(out, m);

        m = NGONVMode.Make(4, "chrome", "Chrome scan", "nv_chrome");
        m.cycle = s.ngoNVCycleChrome;
        m.drain = s.ngoNVDrainChrome;
        m.range = s.ngoNVChromeRange;
        m.walls = s.ngoNVChromeWalls;
        m.people = true;
        m.machines = true;
        m.chrome = true;
        m.outline = s.ngoNVChromeOutlines ? 3 : 0;
        ArrayPush(out, m);

        m = NGONVMode.Make(5, "net", "Net view", "nv_net");
        m.cycle = s.ngoNVCycleNet;
        m.drain = s.ngoNVDrainNet;
        m.range = s.ngoNVNetRange;
        m.walls = true;
        m.people = true;
        m.machines = true;
        m.devices = true;
        m.net = true;
        m.outline = s.ngoNVNetOutlines ? 4 : 0;
        ArrayPush(out, m);

        m = NGONVMode.Make(6, "echo", "Echo", "nv_echo");
        m.cycle = s.ngoNVCycleEcho;
        m.drain = s.ngoNVDrainEcho;
        m.range = s.ngoNVEchoRange;
        m.walls = true;
        m.echo = true;
        ArrayPush(out, m);

        m = NGONVMode.Make(7, "deep", "Deep scan", "nv_deepscan");
        m.cycle = s.ngoNVCycleDeep;
        m.drain = s.ngoNVDrainDeep;
        m.range = s.ngoNVDeepRange;
        m.walls = s.ngoNVDeepWalls;
        m.people = true;
        m.machines = true;
        m.devices = true;
        m.deep = true;
        m.chrome = true;
        ArrayPush(out, m);
        return out;
    }

    public static func Get(list: script_ref<array<ref<NGONVMode>>>, id: Int32) -> ref<NGONVMode> {
        for m in Deref(list) {
            if m.id == id {
                return m;
            }
        }
        return null;
    }

    // the next mode in the cycle after `from` (normal when none is left)
    public static func Next(list: script_ref<array<ref<NGONVMode>>>, from: Int32) -> Int32 {
        let n: Int32 = ArraySize(Deref(list));
        let i: Int32 = 1;
        while i <= n {
            let id: Int32 = (from + i) % n;
            let m: ref<NGONVMode> = NGONVModes.Get(list, id);
            if IsDefined(m) && (id == 0 || m.cycle) {
                return id;
            }
            i += 1;
        }
        return 0;
    }
}
