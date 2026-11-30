//MOC-FLAG --experimental-capabilities
// Capabilities prototype: the parenthetical attributes `capability`,
// `attach` and `anonymous` are only allowed on calls to shared functions.
actor {
  type A = actor { m : shared () -> async () };

  func local() : async () {};

  func f(a : A) : async () {
    let h : Nat32 = 1;
    // Accepted: a call to an actor method.
    await (with capability = h; attach = [h]; anonymous = true) a.m();
    // Rejected (M0280): a local `async` function is a self-call.
    await (with capability = h) local();
    // Rejected (M0280): `async` blocks are self-calls.
    await (with attach = [h]) async {};
    await (with anonymous = true) async ();
    // Ill-typed attribute value.
    await (with capability = "h") a.m();
  };
};
