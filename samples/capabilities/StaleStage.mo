// Capabilities prototype: regression canister for stale call staging.
//
// A modifier staged but never consumed must not leak into a later message.
// The target is `Whoami.mo`. All calls are typed calls to the target: not
// `Prim.call_raw`, which is itself an `async` function (a self-call), so it
// would consume the stage itself and hide the reply's capabilities from
// `Prim.msgCaps()`.
//
// Compile with: moc --experimental-capabilities StaleStage.mo
import Prim "mo:⛔";

actor StaleStage {

  type Target = actor {
    mint : shared Nat64 -> async ();
    whoami : shared () -> async (?Nat64, Nat, Principal);
  };

  type WhoAmI = (?Nat64, Nat, Principal);

  func target(p : Principal) : Target = Prim.actorOfPrincipal<Target>(p);

  var cap : ?Nat32 = null;

  func theCap() : Nat32 {
    let ?h = cap else Prim.trap("no capability yet");
    h
  };

  // Obtains a capability (badge 7) to `t`.
  public func getCap(t : Principal) : async () {
    await target(t).mint(7);
    cap := ?(Prim.msgCaps()[0])
  };

  // Stages modifiers and returns without making any call.
  public func stageAndReturn() : async () {
    Prim.capStageInvoke(theCap());
    Prim.capStageAttach(theCap());
    Prim.capStageSuppressCaller()
  };

  // Stages modifiers and traps without making any call.
  public func stageAndTrap() : async () {
    Prim.capStageInvoke(theCap());
    Prim.capStageAttach(theCap());
    Prim.trap("trapping with modifiers staged")
  };

  // A plain call by principal.
  public func plainWhoami(t : Principal) : async WhoAmI {
    await target(t).whoami()
  };

  // Control: staging right before the call does apply.
  public func stagedWhoami(t : Principal) : async WhoAmI {
    Prim.capStageInvoke(theCap());
    Prim.capStageAttach(theCap());
    await target(t).whoami()
  };

  // Stages, then awaits a plain call: the callback continuation must start
  // with nothing staged even though the stage was consumed by that call.
  // The second call happens in the reply callback and must be plain.
  public func stageAwaitThenPlain(t : Principal) : async WhoAmI {
    Prim.capStageInvoke(theCap());
    ignore await target(t).whoami();
    await target(t).whoami()
  };
};
