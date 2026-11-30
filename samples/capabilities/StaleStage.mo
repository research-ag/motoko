// Capabilities prototype: regression canister for stale call staging.
//
// A modifier staged but never consumed must not leak into a later message.
// The target is the hand-written test canister `cap_canister.wat` of the ic
// repository (raw, non-Candid `mint` / `whoami`), so the calls use `call_raw`.
//
// Compile with: moc --experimental-capabilities StaleStage.mo
import Prim "mo:⛔";

actor StaleStage {

  var cap : ?Nat32 = null;

  func theCap() : Nat32 {
    let ?h = cap else Prim.trap("no capability yet");
    h
  };

  // Obtains a capability (badge 7) to `target` via its raw `mint` method.
  public func getCap(target : Principal) : async () {
    ignore await Prim.call_raw(target, "mint", "\07\00\00\00\00\00\00\00");
    cap := ?(Prim.msgCaps()[0]);
  };

  // Stages modifiers and returns without making any call.
  public func stageAndReturn() : async () {
    Prim.capStageInvoke(theCap());
    Prim.capStageAttach(theCap());
    Prim.capStageSuppressCaller();
  };

  // Stages modifiers and traps without making any call.
  public func stageAndTrap() : async () {
    Prim.capStageInvoke(theCap());
    Prim.capStageAttach(theCap());
    Prim.trap("trapping with modifiers staged");
  };

  // A plain call by principal: returns `whoami`'s raw reply.
  public func plainWhoami(target : Principal) : async Blob {
    await Prim.call_raw(target, "whoami", "")
  };

  // Control: staging right before the call does apply.
  public func stagedWhoami(target : Principal) : async Blob {
    Prim.capStageInvoke(theCap());
    await Prim.call_raw(target, "whoami", "")
  };

  // Stages, then awaits a plain call: the callback continuation must start
  // with nothing staged even though the stage was consumed by that call.
  // The second call happens in the reply callback and must be plain.
  public func stageAwaitThenPlain(target : Principal) : async Blob {
    Prim.capStageInvoke(theCap());
    ignore await Prim.call_raw(target, "whoami", "");
    await Prim.call_raw(target, "whoami", "")
  };
};
