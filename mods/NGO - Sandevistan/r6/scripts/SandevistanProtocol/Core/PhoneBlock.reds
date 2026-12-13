// Sandevistan Protocol - T is the Technique key inside the Sandevistan (2026-12-10, the player: "tech button T that
// works only in the Sandevistan and won't trigger the phone"). While it runs, the phone key (PhoneInteract, T) neither
// opens the phone (the hold) nor answers a call (the release); outside it the phone is untouched. Two gates: the
// phone HUD's own key handler, and the phone system's open request (any other path that asks it to open).
module SandevistanProtocol

public abstract class SPPhone {
    public static func Blocked(game: GameInstance) -> Bool {
        if !SPSettings.Now().phoneBlock {
            return false;
        }
        let sys = SPSystem.Get(game);
        return IsDefined(sys) && sys.Running();
    }
}

@wrapMethod(NewHudPhoneGameController)
protected cb func OnAction(action: ListenerAction, consumer: ListenerActionConsumer) -> Bool {
    if Equals(ListenerAction.GetName(action), n"PhoneInteract") {
        let player = this.GetPlayerControlledObject();
        if IsDefined(player) && SPPhone.Blocked(player.GetGame()) {
            return false;
        }
    }
    return wrappedMethod(action, consumer);
}

@wrapMethod(PhoneSystem)
private func OnUsePhone(request: ref<UsePhoneRequest>) -> Void {
    if SPPhone.Blocked(this.GetGameInstance()) {
        SPLog.Line("phone: kept shut while the Sandevistan runs");
        return;
    }
    wrappedMethod(request);
}
