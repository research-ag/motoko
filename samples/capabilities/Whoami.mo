// Capabilities prototype: a probe target for tests. Reports how it was
// invoked: the badge (if called through a capability), how many capabilities
// came with the request, and the caller as seen by this canister.
//
// Compile with: moc --experimental-capabilities Whoami.mo
import Prim "mo:⛔";

actor Whoami {

  // Mints a capability to this canister with `badge` and attaches it to the reply.
  public func mint(badge : Nat64) : async () {
    let h = Prim.capMint(badge);
    Prim.replyAttachCap(h);
    Prim.capDrop(h)
  };

  public shared ({ caller }) func whoami() : async (?Nat64, Nat, Principal) {
    let caps = Prim.msgCaps();
    for (h in caps.values()) { Prim.capDrop(h) };
    (Prim.msgBadge(), caps.size(), caller)
  };

  // Like `whoami`, and echoes its argument (used to pass a result computed
  // in the call's arguments).
  public shared ({ caller }) func whoamiWith(x : ?Nat64) : async (?Nat64, ?Nat64, Nat, Principal) {
    let caps = Prim.msgCaps();
    for (h in caps.values()) { Prim.capDrop(h) };
    (x, Prim.msgBadge(), caps.size(), caller)
  };
};
