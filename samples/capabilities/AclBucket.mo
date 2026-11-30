// Capabilities prototype, confused-deputy demo: the ACL baseline. A blob
// store that authorizes every request by the caller's principal. Paths are
// "folder/name"; each folder has a list of principals allowed to use it (the
// first is the owner, who may share it).
//
// Compare with Bucket.mo, which has no caller checks at all.
import Prim "mo:⛔";

actor AclBucket {

  var acl : [(Text, [Principal])] = []; // folder -> members (first = owner)
  var files : [(Text, Blob)] = [];

  func append<T>(xs : [T], x : T) : [T] =
    Prim.Array_tabulate<T>(xs.size() + 1, func i = if (i < xs.size()) xs[i] else x);

  func folderOf(path : Text) : Text {
    var f = "";
    for (c in path.chars()) {
      if (c == '/') return f;
      f #= Prim.charToText(c)
    };
    Prim.trap("path must be folder/name")
  };

  func members(folder : Text) : ?[Principal] {
    for ((f, ps) in acl.values()) { if (f == folder) return ?ps };
    null
  };

  func check(caller : Principal, path : Text) {
    let ?ps = members(folderOf(path)) else Prim.trap("no such folder");
    for (p in ps.values()) { if (p == caller) return };
    Prim.trap("access denied")
  };

  public shared ({ caller }) func createFolder(folder : Text) : async () {
    if (members(folder) != null) Prim.trap("folder exists");
    acl := append<(Text, [Principal])>(acl, (folder, [caller]))
  };

  public shared ({ caller }) func share(folder : Text, p : Principal) : async () {
    let ?ps = members(folder) else Prim.trap("no such folder");
    if (ps[0] != caller) Prim.trap("only the owner may share");
    acl := Prim.Array_tabulate<(Text, [Principal])>(
      acl.size(),
      func i = if (acl[i].0 == folder) (folder, append<Principal>(ps, p)) else acl[i]
    )
  };

  public shared ({ caller }) func get(path : Text) : async ?Blob {
    check(caller, path);
    for ((n, d) in files.values()) { if (n == path) return ?d };
    null
  };

  public shared ({ caller }) func put(path : Text, data : Blob) : async () {
    check(caller, path);
    for ((n, _) in files.values()) {
      if (n == path) {
        files := Prim.Array_tabulate<(Text, Blob)>(
          files.size(),
          func i = if (files[i].0 == path) (path, data) else files[i]
        );
        return
      }
    };
    files := append<(Text, Blob)>(files, (path, data))
  };
};
