// Capabilities prototype: a deputy that only uses the capabilities it is given.
// It never names folders or principals of its customers, so it cannot be
// confused into using its own authority on someone else's behalf.
//
// Compile with: moc --experimental-capabilities Transcoder.mo
import Prim "mo:⛔";

actor Transcoder {

  type Folder = actor {
    get : shared Text -> async ?Blob;
    put : shared (Text, Blob) -> async ();
  };

  // The output capability of the last job. A well-behaved deputy would drop
  // it; this one keeps it, to show that the customer's revocation takes
  // effect regardless of what the deputy does.
  var lastLease : ?Nat32 = null;

  func transform(b : Blob) : Blob = Prim.encodeUtf8("transcoded(" # debug_show (b.size()) # " bytes)");

  // Expects two capabilities with the request: [source folder, destination folder].
  public func transcode(name : Text) : async () {
    let caps = Prim.msgCaps();
    if caps.size() != 2 { Prim.trap("expected two folder capabilities") };
    let src = caps[0];
    let dst = caps[1];
    // The folder both capabilities point to. A `capability` attribute must
    // target the actor the call is made on (checked at runtime).
    let folder = Prim.actorOfPrincipal<Folder>(Prim.capTarget(src));

    let ?input = await (with capability = src) folder.get(name) else Prim.trap("no such file");

    // `anonymous`: carry no ambient authority of our own.
    await (with capability = dst; anonymous = true) folder.put(name # ".mp4", transform(input));

    Prim.capDrop(src);
    switch lastLease {
      case ?old { Prim.capDrop(old) }
      case null {}
    };
    lastLease := ?dst
  };

  // Tries to write through the retained output capability. Returns "ok" on
  // success, otherwise the reject message.
  public func probeLease() : async Text {
    let ?dst = lastLease else return "no lease";
    let folder = Prim.actorOfPrincipal<Folder>(Prim.capTarget(dst));
    try {
      await (with capability = dst) folder.put("intruder.txt", "overwritten");
      "ok"
    } catch e {
      Prim.errorMessage(e)
    }
  };
};
