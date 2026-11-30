//MOC-FLAG -W=M0212
// Capabilities prototype: without `--experimental-capabilities` the
// parenthetical attributes `capability`, `attach` and `anonymous` are
// unrecognised (M0212, here downgraded to a warning) and the call is a plain
// call.
import Prim "mo:⛔";

actor A {
  public shared ({ caller }) func m() : async Principal { caller };

  public func go() : async () {
    let c = await (with capability = 1) A.m();
    Prim.debugPrint(debug_show (c == Prim.principalOfActor(A)));
    let d = await (with attach = [1, 2]; anonymous = true) A.m();
    Prim.debugPrint(debug_show (d == Prim.principalOfActor(A)));
  };
};
//CALL ingress go "DIDL\x00\x00"
