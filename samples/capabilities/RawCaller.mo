// Capabilities prototype: raw calls with capabilities via `Prim.callRawWithCaps`.
//
// The target is the hand-written test canister `cap_canister.wat` of the ic
// repository (raw, non-Candid `mint` / `whoami`), which can only be called
// with raw calls. Staging (`Prim.capStage*`) does not work for raw calls,
// because `Prim.call_raw` is itself an `async` function (a self-call);
// `callRawWithCaps` takes the modifiers as arguments instead.
//
// Compile with: moc --experimental-capabilities RawCaller.mo
import Prim "mo:⛔";

actor RawCaller {

  var cap : ?Nat32 = null;

  func theCap() : Nat32 {
    let ?h = cap else Prim.trap("no capability yet");
    h
  };

  // Obtains a capability (badge 7) to `t` via its raw `mint` method, which
  // attaches it to the reply. Returns how many capabilities came back.
  public func getCap(t : Principal) : async Nat {
    let (_, caps) = await Prim.callRawWithCaps(null, [], false, t, "mint", "\07\00\00\00\00\00\00\00");
    cap := ?caps[0];
    caps.size()
  };

  // Calls `whoami` through the capability. The callee given is deliberately
  // bogus (the anonymous principal): the replica routes the call to the
  // capability's target.
  public func invokeWhoami(suppressCaller : Bool) : async Blob {
    let bogus = Prim.principalOfBlob("\04");
    let (reply, _) = await Prim.callRawWithCaps(?theCap(), [], suppressCaller, bogus, "whoami", "");
    reply
  };

  // A plain call to `t` that transfers a copy of the capability.
  public func attachWhoami(t : Principal) : async Blob {
    let (reply, _) = await Prim.callRawWithCaps(null, [theCap()], false, t, "whoami", "");
    reply
  };

  // A plain `call_raw` carries no capability.
  public func plainWhoami(t : Principal) : async Blob {
    await Prim.call_raw(t, "whoami", "")
  };
};
