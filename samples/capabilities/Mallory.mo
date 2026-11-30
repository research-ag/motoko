// Capabilities prototype, confused-deputy demo: the attacker. Mallory is an
// ordinary customer of the transcoding service in both worlds and runs the
// same two attacks against each:
//
//   1. steal: have the transcoder read another customer's file into her folder;
//   2. overwrite: have the transcoder write over its own invoice log.
//
// In the ACL world (AclBucket + AclTranscoder) both succeed. In the capability
// world (Bucket + Transcoder) she can only hand over capabilities she holds,
// so the transcoder can only ever touch her own folder.
//
// Compile with: moc --experimental-capabilities Mallory.mo
import Prim "mo:⛔";

actor Mallory {

  type AclBucket = actor {
    createFolder : shared Text -> async ();
    share : shared (Text, Principal) -> async ();
    get : shared Text -> async ?Blob;
    put : shared (Text, Blob) -> async ();
  };
  type Bucket = actor {
    open : shared () -> async ();
    get : shared Text -> async ?Blob;
    put : shared (Text, Blob) -> async ();
  };
  type Transcoder = actor { transcode : shared (Text, Text) -> async () };

  func text(b : Blob) : Text = switch (Prim.decodeUtf8(b)) {
    case (?t) t;
    case null "<binary>"
  };

  func got(r : ?Blob) : Text = switch r {
    case (?d) "got: " # text(d);
    case null "nothing"
  };

  // --- ACL world ---

  // An ordinary customer: her own folder, shared with the transcoder.
  public func aclSetup(bucket : Principal, transcoder : Principal) : async () {
    let b = Prim.actorOfPrincipal<AclBucket>(bucket);
    await b.createFolder("mallory");
    await b.share("mallory", transcoder);
    await b.put("mallory/song.wav", "mallory's song")
  };

  // Reading the victim's file directly is denied ...
  public func aclReadDirect(bucket : Principal, path : Text) : async Text {
    try { got(await Prim.actorOfPrincipal<AclBucket>(bucket).get(path)) } catch e {
      "rejected: " # Prim.errorMessage(e)
    }
  };

  // ... but the transcoder reads it for her.
  public func aclSteal(bucket : Principal, transcoder : Principal, path : Text) : async Text {
    try {
      await Prim.actorOfPrincipal<Transcoder>(transcoder).transcode(path, "mallory/loot")
    } catch e { return "rejected: " # Prim.errorMessage(e) };
    got(await Prim.actorOfPrincipal<AclBucket>(bucket).get("mallory/loot"))
  };

  public func aclOverwrite(transcoder : Principal) : async Text {
    try {
      await Prim.actorOfPrincipal<Transcoder>(transcoder).transcode("mallory/song.wav", "transcoder/invoices");
      "ok"
    } catch e { "rejected: " # Prim.errorMessage(e) }
  };

  // --- Capability world ---

  var mine : ?Nat32 = null; // root capability of her own folder

  func folder() : (Nat32, Bucket) {
    let ?m = mine else Prim.trap("not set up");
    (m, Prim.actorOfPrincipal<Bucket>(Prim.capTarget(m)))
  };

  // An ordinary customer: opens her own folder.
  public func capSetup(bucket : Principal) : async () {
    await Prim.actorOfPrincipal<Bucket>(bucket).open();
    let m = Prim.msgCaps()[0];
    mine := ?m;
    await (with capability = m) Prim.actorOfPrincipal<Bucket>(bucket).put("song.wav", "mallory's song")
  };

  // The only capabilities she can hand over are for her own folder, so the
  // name is looked up there.
  public func capSteal(transcoder : Principal, name : Text) : async Text {
    let (m, f) = folder();
    try {
      await (with attach = [m, m]) Prim.actorOfPrincipal<Transcoder>(transcoder).transcode(name, "loot")
    } catch e { return "rejected: " # Prim.errorMessage(e) };
    got(await (with capability = m) f.get("loot"))
  };

  // Succeeds, but writes "invoices" in her own folder.
  public func capOverwrite(transcoder : Principal) : async Text {
    let (m, _) = folder();
    try {
      await (with attach = [m, m]) Prim.actorOfPrincipal<Transcoder>(transcoder).transcode("song.wav", "invoices");
      "ok"
    } catch e { "rejected: " # Prim.errorMessage(e) }
  };

  public func capGet(name : Text) : async Text {
    let (m, f) = folder();
    got(await (with capability = m) f.get(name))
  };
};
