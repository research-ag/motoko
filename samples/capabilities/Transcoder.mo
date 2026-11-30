// Capabilities prototype: a deputy that only uses the capabilities it is given.
// It never names folders or principals of its customers, so it cannot be
// confused into using its own authority on someone else's behalf. Its own
// authority (the folder holding its invoice log) is a capability it never
// pairs with a name chosen by a customer.
//
// Compare with AclTranscoder.mo (see Mallory.mo for the attacks).
//
// Compile with: moc --experimental-capabilities Transcoder.mo
import Prim "mo:⛔";

actor Transcoder {

  type Folder = actor {
    open : shared () -> async ();
    get : shared Text -> async ?Blob;
    put : shared (Text, Blob) -> async ();
  };

  // The output capability of the last job. A well-behaved deputy would drop
  // it; this one keeps it, to show that the customer's revocation takes
  // effect regardless of what the deputy does.
  var lastLease : ?Nat32 = null;

  // The transcoder's own folder (set by `init`; without it, no billing).
  var books : ?Nat32 = null;

  func folderOf(cap : Nat32) : Folder = Prim.actorOfPrincipal<Folder>(Prim.capTarget(cap));

  func text(b : Blob) : Text = switch (Prim.decodeUtf8(b)) {
    case (?t) t;
    case null "<binary>"
  };

  func transform(b : Blob) : Blob = Prim.encodeUtf8("transcoded(" # text(b) # ")");

  // Opens the transcoder's own folder in `bucket` with an empty invoice log.
  public func init(bucket : Principal) : async () {
    await Prim.actorOfPrincipal<Folder>(bucket).open();
    let b = Prim.msgCaps()[0];
    books := ?b;
    await (with capability = b) folderOf(b).put("invoices", "")
  };

  // Expects two capabilities with the request: [source folder, destination
  // folder]. `src` and `dst` are names within those folders.
  public shared ({ caller }) func transcode(src : Text, dst : Text) : async () {
    let caps = Prim.msgCaps();
    if (caps.size() != 2) { Prim.trap("expected two folder capabilities") };
    let srcCap = caps[0];
    let dstCap = caps[1];

    // A `capability` attribute must target the actor the call is made on
    // (checked at runtime).
    let ?input = await (with capability = srcCap) folderOf(srcCap).get(src) else Prim.trap("no such file");

    // `anonymous`: carry no ambient authority of our own.
    await (with capability = dstCap; anonymous = true) folderOf(dstCap).put(dst, transform(input));

    switch books {
      case (?b) {
        let old = switch (await (with capability = b) folderOf(b).get("invoices")) {
          case (?d) text(d);
          case null ""
        };
        await (with capability = b) folderOf(b).put("invoices", Prim.encodeUtf8(old # "job for " # debug_show (caller) # "\n"))
      };
      case null {}
    };

    Prim.capDrop(srcCap);
    switch lastLease {
      case (?old) { Prim.capDrop(old) };
      case null {}
    };
    lastLease := ?dstCap
  };

  public func invoices() : async Text {
    let ?b = books else return "";
    switch (await (with capability = b) folderOf(b).get("invoices")) {
      case (?d) text(d);
      case null ""
    }
  };

  // Tries to write through the retained output capability. Returns "ok" on
  // success, otherwise the reject message.
  public func probeLease() : async Text {
    let ?dst = lastLease else return "no lease";
    try {
      await (with capability = dst) folderOf(dst).put("intruder.txt", "overwritten");
      "ok"
    } catch e {
      Prim.errorMessage(e)
    }
  };
};
