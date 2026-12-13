// Sandevistan Dodge's helper (2026-12-05). Part of "Local Fixes - Game 2.5 compatibility". Used by our copy of
// Sandevistan Dodge's loader (bin\x64\plugins\cyber_engine_tweaks\mods\Sandevistan Dodge\init.lua, made by
// dev_tools\make_sandevistan_dodge_fix.py); harmless without that mod.
//
// Seen: on every load of 2026-12-05 (both Vortex profiles) the mod's Lua could not read V's OS slots - V's equipment
// data came back empty both through EquipmentSystem.GetData(player) and through the equipment system's
// GetPlayerData(player) - and HasSandevistan read 0, while the player's Militech Falcon (a vanilla Sandevistan,
// HasSandevistan +1) works on the normal cyberware button. The game's own scripts read the same data fine. So the
// reading moves here: V's equipment entry is picked from the equipment system's own list (the entry whose owner is the
// local player, else the one whose owner is a player puppet), and nothing depends on the object Lua would pass in.
//
// Only numbers, strings and ItemIDs (plain values) go to Lua, never game objects (AGENTS.md):
//   SlotCount()      items in V's OS area, locked slots included (Cyberware-EX adds slots there); -1 = V's entry not found
//   SlotItem(i)      the item in OS slot i (ItemID.None() when empty)
//   Stat()           HasSandevistan of the owner of that entry; -1 = not found
//   Use(item)        the game's own item use (the cyberware button's path) with that owner as the user
//   UseAnyCharge(item)  the same, with the "full Sandevistan charge" rule read as "any charge" - no TweakDB change
//                    (2026-12-07; -1 = entry not found, 0 = nothing used, 1 = used)
//   Report()         one line for sandevistan_report.txt: how V's entry was found and whether its owner is the local
//                    player (if not, that is the reason the Lua reads failed)

@addMethod(EquipmentSystem)
public func LFPlayerEquipment(preferred: ref<GameObject>, out how: Int32) -> ref<EquipmentSystemPlayerData> {
  // how: 1 = the owner is the local player, 2 = the owner is another player puppet, 0 = none
  let fallback: ref<EquipmentSystemPlayerData>;
  let i: Int32 = 0;
  how = 0;
  while i < ArraySize(this.m_ownerData) {
    let data: ref<EquipmentSystemPlayerData> = this.m_ownerData[i];
    if IsDefined(data) {
      let owner: ref<ScriptedPuppet> = data.GetOwner();
      if IsDefined(owner) {
        if IsDefined(preferred) && Equals(owner.GetEntityID(), preferred.GetEntityID()) {
          how = 1;
          return data;
        }
        if !IsDefined(fallback) && IsDefined(owner as PlayerPuppet) {
          fallback = data;
        }
      }
    }
    i += 1;
  }
  if IsDefined(fallback) {
    how = 2;
  }
  return fallback;
}

@addMethod(EquipmentSystem)
public func LFOwnerCount() -> Int32 {
  return ArraySize(this.m_ownerData);
}

public class LFSandyDodge extends ScriptableSystem {
  private func Local() -> ref<GameObject> {
    return GameInstance.GetPlayerSystem(this.GetGameInstance()).GetLocalPlayerMainGameObject();
  }

  private func Equipment() -> ref<EquipmentSystem> {
    return GameInstance.GetScriptableSystemsContainer(this.GetGameInstance()).Get(n"EquipmentSystem") as EquipmentSystem;
  }

  private func Data(out how: Int32) -> ref<EquipmentSystemPlayerData> {
    how = 0;
    let system: ref<EquipmentSystem> = this.Equipment();
    if !IsDefined(system) {
      return null;
    }
    return system.LFPlayerEquipment(this.Local(), how);
  }

  public func SlotCount() -> Int32 {
    let how: Int32;
    let data: ref<EquipmentSystemPlayerData> = this.Data(how);
    if !IsDefined(data) {
      return -1;
    }
    return data.GetNumberOfSlots(gamedataEquipmentArea.SystemReplacementCW, true);
  }

  public func SlotItem(i: Int32) -> ItemID {
    let how: Int32;
    let data: ref<EquipmentSystemPlayerData> = this.Data(how);
    if !IsDefined(data) || i < 0 || i >= data.GetNumberOfSlots(gamedataEquipmentArea.SystemReplacementCW, true) {
      return ItemID.None();
    }
    return data.GetItemInEquipSlot(gamedataEquipmentArea.SystemReplacementCW, i);
  }

  public func Stat() -> Float {
    let how: Int32;
    let data: ref<EquipmentSystemPlayerData> = this.Data(how);
    if !IsDefined(data) || !IsDefined(data.GetOwner()) {
      return -1.0;
    }
    return GameInstance.GetStatsSystem(this.GetGameInstance())
      .GetStatValue(Cast<StatsObjectID>(data.GetOwner().GetEntityID()), gamedataStatType.HasSandevistan);
  }

  public func Use(item: ItemID) -> Bool {
    let how: Int32;
    let data: ref<EquipmentSystemPlayerData> = this.Data(how);
    if !IsDefined(data) || !IsDefined(data.GetOwner()) || !ItemID.IsValid(item) {
      return false;
    }
    return ItemActionsHelper.UseItem(data.GetOwner(), item);
  }

  // (2026-12-07) The hold's own start without touching game data. The game lets a Sandevistan start only at full
  // charge: one rule in the item action's list ("SandevistanCharge Equal 100 %"). The mod rewrote that rule's records
  // to "more than 0 %" and rebuilt them (TweakDB:Update) around every press, and back after - the leading suspect of
  // the 12-07 freezes (one came in the second of a hold press). Here the action's rules are checked one by one as the
  // game checks them (RPGManager.CheckPrereq), only a full-charge rule reads as "any charge left"; an action without
  // such a rule goes the game's own way (ProcessItemAction). Returns -1 when V's equipment entry is not found (the Lua
  // then takes the old way), 0 when nothing was used, 1 when an action ran.
  public func UseAnyCharge(item: ItemID) -> Int32 {
    let how: Int32;
    let data: ref<EquipmentSystemPlayerData> = this.Data(how);
    if !IsDefined(data) || !IsDefined(data.GetOwner()) || !ItemID.IsValid(item) {
      return -1;
    }
    let owner: ref<GameObject> = data.GetOwner();
    let game: GameInstance = owner.GetGame();
    let itemData: wref<gameItemData> = RPGManager.GetItemData(game, owner, item);
    let actions: array<wref<ObjectAction_Record>> = ItemActionsHelper.GetItemCustonActions(item);
    let used: Bool = false;
    let i: Int32 = 0;
    while i < ArraySize(actions) {
      let record: wref<ObjectAction_Record> = actions[i];
      if IsDefined(record) {
        let prereqs: array<wref<IPrereq_Record>>;
        record.InstigatorPrereqs(prereqs);
        if !this.HasFullCharge(prereqs) {
          if ItemActionsHelper.ProcessItemAction(game, owner, itemData, record.GetID(), true) {
            used = true;
          }
        } else {
          if this.AllPass(prereqs, owner, true) {
            let action: ref<BaseItemAction> = ItemActionsHelper.SetupItemAction(game, owner, itemData, record.GetID(), true);
            if IsDefined(action) {
              action.ProcessRPGAction(game);
              used = true;
            }
          }
        }
      }
      i += 1;
    }
    return used ? 1 : 0;
  }

  // A "full Sandevistan charge" rule: SandevistanCharge, 99 or more, Equal / GreaterOrEqual (the same test as the mod's
  // Lua finder, so the same rules count).
  private func IsFullCharge(p: wref<IPrereq_Record>) -> Bool {
    let strong: ref<IPrereq_Record> = p;
    let pool: ref<StatPoolPrereq_Record> = strong as StatPoolPrereq_Record;
    if !IsDefined(pool) || NotEquals(pool.StatPoolType(), n"SandevistanCharge") || pool.GetValueToCheckCount() < 1 {
      return false;
    }
    let first: ref<ConstantStatModifier_Record> = pool.GetValueToCheckItemHandle(0) as ConstantStatModifier_Record;
    if !IsDefined(first) || first.Value() < 99.0 {
      return false;
    }
    let cmp: CName = pool.ComparisonType();
    return Equals(cmp, n"Equal") || Equals(cmp, n"GreaterOrEqual");
  }

  private func HasFullCharge(prereqs: array<wref<IPrereq_Record>>) -> Bool {
    let i: Int32 = 0;
    while i < ArraySize(prereqs) {
      if this.Contains(prereqs[i]) {
        return true;
      }
      i += 1;
    }
    return false;
  }

  private func Contains(p: wref<IPrereq_Record>) -> Bool {
    if this.IsFullCharge(p) {
      return true;
    }
    let strong: ref<IPrereq_Record> = p;
    let multi: ref<MultiPrereq_Record> = strong as MultiPrereq_Record;
    if !IsDefined(multi) {
      return false;
    }
    let nested: array<wref<IPrereq_Record>>;
    multi.NestedPrereqs(nested);
    return this.HasFullCharge(nested);
  }

  // all = true: every rule must hold (an action's list, an AND group); false: one is enough (an OR group).
  private func AllPass(prereqs: array<wref<IPrereq_Record>>, owner: ref<GameObject>, all: Bool) -> Bool {
    if ArraySize(prereqs) == 0 {
      return true;
    }
    let i: Int32 = 0;
    while i < ArraySize(prereqs) {
      let ok: Bool = this.Pass(prereqs[i], owner);
      if all && !ok {
        return false;
      }
      if !all && ok {
        return true;
      }
      i += 1;
    }
    return all;
  }

  private func Pass(p: wref<IPrereq_Record>, owner: ref<GameObject>) -> Bool {
    if !IsDefined(p) {
      return true;
    }
    if this.IsFullCharge(p) {
      return GameInstance.GetStatPoolsSystem(owner.GetGame())
        .GetStatPoolValue(Cast<StatsObjectID>(owner.GetEntityID()), gamedataStatPoolType.SandevistanCharge, true) > 0.0;
    }
    if this.Contains(p) {
      let strong: ref<IPrereq_Record> = p;
      let multi: ref<MultiPrereq_Record> = strong as MultiPrereq_Record;
      let nested: array<wref<IPrereq_Record>>;
      multi.NestedPrereqs(nested);
      return this.AllPass(nested, owner, !Equals(multi.AggregationType(), n"OR"));
    }
    return RPGManager.CheckPrereq(p, owner);
  }

  public func Report() -> String {
    let system: ref<EquipmentSystem> = this.Equipment();
    if !IsDefined(system) {
      return "game-side helper: the equipment system is not there";
    }
    let player: ref<GameObject> = this.Local();
    let how: Int32;
    let data: ref<EquipmentSystemPlayerData> = system.LFPlayerEquipment(player, how);
    let found: String = "not found";
    if how == 1 {
      found = "found (its owner is the local player)";
    } else {
      if how == 2 {
        found = "found through another player puppet (NOT the local player - the reason Lua's reads failed)";
      }
    }
    let localStat: String = "no local player";
    if IsDefined(player) {
      localStat = FloatToString(GameInstance.GetStatsSystem(this.GetGameInstance())
        .GetStatValue(Cast<StatsObjectID>(player.GetEntityID()), gamedataStatType.HasSandevistan));
    }
    let slots: Int32 = -1;
    if IsDefined(data) {
      slots = data.GetNumberOfSlots(gamedataEquipmentArea.SystemReplacementCW, true);
    }
    return "game-side helper: equipment entries " + IntToString(system.LFOwnerCount()) + ", V's entry " + found
      + ", OS slots " + IntToString(slots) + ", HasSandevistan on its owner " + FloatToString(this.Stat())
      + ", on the local player " + localStat;
  }
}
