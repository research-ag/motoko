// Capabilities prototype: a deputy that only uses the capabilities it is given.
// It never names folders or principals of its customers, so it cannot be
// confused into using its own authority on someone else's behalf.
//
// Compile with: moc --experimental-capabilities Transcoder.mo
import Prim "mo:⛔";

persistent actor Transcoder {

  type Folder = actor {
    get : shared Text -> async ?Blob;
    put : shared (Text, Blob) -> async ();
  };

  func transform(b : Blob) : Blob = Prim.encodeUtf8("transcoded(" # debug_show (b.size()) # " bytes)");

  // Expects two capabilities with the request: [source folder, destination folder].
  public func transcode(name : Text) : async () {
    let caps = Prim.msgCaps();
    if (caps.size() != 2) Prim.trap("expected two folder capabilities");
    let src = caps[0];
    let dst = caps[1];
    // A typed reference, only to get Candid encoding; the call is routed by the capability.
    let folder = Prim.actorOfPrincipal<Folder>(Prim.capTarget(src));

    Prim.capStageInvoke(src);
    let ?input = await folder.get(name) else Prim.trap("no such file");

    Prim.capStageInvoke(dst);
    Prim.capStageSuppressCaller(); // carry no ambient authority of our own
    await folder.put(name # ".mp4", transform(input));

    Prim.capDrop(src);
    Prim.capDrop(dst);
  };
};
