// Capabilities prototype: a multi-tenant blob store without any caller checks.
// Holding a folder capability *is* the permission. The badge of the capability
// a request arrives through identifies the folder and the access mode.
//
// Compile with: moc --experimental-capabilities Bucket.mo
import Prim "mo:⛔";

actor Bucket {

  type Grant = { folder : Nat; readOnly : Bool };

  var files : [(Text, Blob)] = [];
  var grants : [(Nat64, Grant)] = []; // badge -> grant
  var nextFolder = 0;
  var nextBadge : Nat64 = 0;

  func lookupGrant(badge : Nat64) : ?Grant {
    for ((b, g) in grants.values()) { if b == badge { return ?g } };
    null
  };

  // The grant of the capability this request was sent through.
  func grant() : Grant {
    switch Prim.msgBadge() {
      case null { Prim.trap("this method requires a folder capability") }
      case ?badge {
        switch lookupGrant(badge) {
          case null { Prim.trap("unknown badge") }
          case ?g { g }
        }
      }
    }
  };

  // Mints a capability for `g` and attaches it to the reply.
  func replyWith(g : Grant) {
    nextBadge += 1;
    grants := Prim.Array_tabulate<(Nat64, Grant)>(
      grants.size() + 1,
      func i = if i < grants.size() { grants[i] } else { (nextBadge, g) }
    );
    let h = Prim.capMint(nextBadge);
    Prim.replyAttachCap(h);
    // The caller gets a copy; the bucket does not need to keep one. (The
    // replica resolves attached handles before it applies drops.)
    Prim.capDrop(h)
  };

  func key(g : Grant, name : Text) : Text = debug_show (g.folder) # "/" # name;

  // Public facet: anyone can open a new folder and gets its root capability.
  public func open() : async () {
    nextFolder += 1;
    replyWith({ folder = nextFolder; readOnly = false })
  };

  // --- Methods invoked through a folder capability ---

  public func get(name : Text) : async ?Blob {
    let k = key(grant(), name);
    for ((n, d) in files.values()) { if n == k { return ?d } };
    null
  };

  public func put(name : Text, data : Blob) : async () {
    let g = grant();
    if g.readOnly { Prim.trap("read-only capability") };
    let k = key(g, name);
    for ((n, _) in files.values()) {
      if (n == k) {
        files := Prim.Array_tabulate<(Text, Blob)>(
          files.size(),
          func i = if (files[i].0 == k) { (k, data) } else { files[i] }
        );
        return
      }
    };
    files := Prim.Array_tabulate<(Text, Blob)>(
      files.size() + 1,
      func i = if i < files.size() { files[i] } else { (k, data) }
    )
  };

  // Attenuation: a read-only view of the same folder.
  public func readOnly() : async () {
    let g = grant();
    replyWith({ g with readOnly = true })
  };

  // A separately revocable copy (caretaker pattern): same rights, new badge.
  public func lease() : async () {
    replyWith(grant())
  };

  // Revokes the capability this request was sent through (and all its copies).
  public func revoke() : async () {
    switch Prim.msgBadge() {
      case ?badge { Prim.capRevoke(badge) }
      case null { Prim.trap("revoke requires a capability") }
    }
  };
};
