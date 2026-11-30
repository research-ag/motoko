// Capabilities prototype: without `--experimental-capabilities` the
// parenthetical attributes `capability`, `attach` and `anonymous` are
// unrecognised (M0212, an error by default).
actor {
  type A = actor { m : shared () -> async () };

  func _f(a : A) : async () {
    await (with capability = 1) a.m();
    await (with attach = [1]; anonymous = true) a.m();
  };
};
