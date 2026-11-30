// Capabilities prototype, confused-deputy demo: the ACL baseline deputy.
// Customers share their folders in AclBucket with the transcoder and name the
// source and destination by path. The transcoder accesses both with its *own*
// authority, which also covers its own invoice log, so a customer can make it
// read files the customer cannot read, or overwrite the invoices.
//
// Compare with Transcoder.mo.
import Prim "mo:⛔";

actor AclTranscoder {

  type Bucket = actor {
    createFolder : shared Text -> async ();
    get : shared Text -> async ?Blob;
    put : shared (Text, Blob) -> async ();
  };

  var bucketId : ?Principal = null;

  func bucket() : Bucket {
    let ?p = bucketId else Prim.trap("not set up");
    Prim.actorOfPrincipal<Bucket>(p)
  };

  func text(b : Blob) : Text = switch (Prim.decodeUtf8(b)) {
    case (?t) t;
    case null "<binary>"
  };

  func transform(b : Blob) : Blob = Prim.encodeUtf8("transcoded(" # text(b) # ")");

  // Creates the transcoder's own folder with an empty invoice log.
  public func init(b : Principal) : async () {
    bucketId := ?b;
    await bucket().createFolder("transcoder");
    await bucket().put("transcoder/invoices", "")
  };

  public shared ({ caller }) func transcode(src : Text, dst : Text) : async () {
    let b = bucket();
    let ?input = await b.get(src) else Prim.trap("no such file");
    await b.put(dst, transform(input));
    let old = switch (await b.get("transcoder/invoices")) {
      case (?d) text(d);
      case null ""
    };
    await b.put("transcoder/invoices", Prim.encodeUtf8(old # "job for " # debug_show (caller) # "\n"))
  };

  public func invoices() : async Text {
    switch (await bucket().get("transcoder/invoices")) {
      case (?d) text(d);
      case null ""
    }
  };
};
