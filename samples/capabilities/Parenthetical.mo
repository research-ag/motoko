// Capabilities prototype: the parenthetical call attributes
// `(with capability = h; attach = [...]; anonymous = b) actor.method(args)`.
//
// The target is `Whoami.mo`.
//
// Compile with: moc --experimental-capabilities Parenthetical.mo
import Prim "mo:⛔";

actor Parenthetical {

  type Target = actor {
    mint : shared Nat64 -> async ();
    whoami : shared () -> async (?Nat64, Nat, Principal);
    whoamiWith : shared ?Nat64 -> async (?Nat64, ?Nat64, Nat, Principal);
  };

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

  // The arguments contain an `await` of another call. The attributes apply
  // to the annotated call only: the inner call is plain (its badge, passed
  // through as the first component, is null), the outer one carries badge 7
  // and one attached capability.
  public func awaitInArgs(t : Principal) : async (?Nat64, ?Nat64, Nat, Principal) {
    let w = target(t);
    await (with capability = theCap(); attach = [theCap()]) w.whoamiWith((await w.whoami()).0)
  };

  // Invoke through the capability with the caller suppressed.
  public func anonymousCall(t : Principal) : async (?Nat64, Nat, Principal) {
    await (with capability = theCap(); anonymous = true) target(t).whoami()
  };

  // The capability targets a different canister than the actor the call is
  // made on: traps instead of silently calling a different canister.
  public func wrongTarget(other : Principal) : async (?Nat64, Nat, Principal) {
    await (with capability = theCap()) target(other).whoami()
  };

  // A following plain call carries nothing.
  public func plainCall(t : Principal) : async (?Nat64, Nat, Principal) {
    await target(t).whoami()
  };
};
