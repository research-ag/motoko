// Capabilities prototype: a user's agent canister that delegates a job with
// least privilege: a read-only view of its folder and a revocable lease for
// the output, both passed to the transcoder explicitly.
//
// Compile with: moc --experimental-capabilities Alice.mo
import Prim "mo:⛔";

actor Alice {

  type Bucket = actor {
    open : shared () -> async ();
    get : shared Text -> async ?Blob;
    put : shared (Text, Blob) -> async ();
    readOnly : shared () -> async ();
    lease : shared () -> async ();
    revoke : shared () -> async ();
  };
  type Transcoder = actor { transcode : shared (Text, Text) -> async () };

  var root : ?Nat32 = null;
  var bucketId : ?Principal = null;

  func bucket() : Bucket {
    let ?p = bucketId else Prim.trap("not set up");
    Prim.actorOfPrincipal<Bucket>(p)
  };
  func rootCap() : Nat32 {
    let ?r = root else Prim.trap("not set up");
    r
  };

  public func setup(b : Principal) : async () {
    bucketId := ?b;
    await bucket().open();
    root := ?(Prim.msgCaps()[0]);
    await (with capability = rootCap()) bucket().put("holiday.mov", "raw video bytes");
  };

  public func runJob(t : Principal) : async ?Blob {
    let b = bucket();
    await (with capability = rootCap()) b.readOnly();
    let ro = Prim.msgCaps()[0];
    await (with capability = rootCap()) b.lease();
    let out = Prim.msgCaps()[0];

    await (with attach = [ro, out]) Prim.actorOfPrincipal<Transcoder>(t).transcode("holiday.mov", "holiday.mp4");

    // Job done: revoke the output lease (the transcoder's copy dies with it).
    await (with capability = out) b.revoke();
    Prim.capDrop(ro);
    Prim.capDrop(out);

    await (with capability = rootCap()) b.get("holiday.mp4")
  };
};
