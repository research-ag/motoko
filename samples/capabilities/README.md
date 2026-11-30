# Capabilities prototype samples

Motoko canisters for the kernel-held capabilities prototype. Each canister has
a capability list held by the replica; a capability is an unforgeable
`(target canister, badge)` reference, and Motoko code sees it as a `Nat32`
handle.

- **Design:** [`CAPABILITIES.md`](https://github.com/research-ag/ic/blob/caps-prototype/CAPABILITIES.md)
  in research-ag/ic, branch `caps-prototype`. It covers the model, System API,
  replica changes, the Motoko surface, limitations and open questions.
- **Replica and tests:** [research-ag/ic#1](https://github.com/research-ag/ic/pull/1).

These samples need a replica built from that branch: on a standard replica
the capability system calls do not exist.

## Samples

| File | What it is |
| --- | --- |
| `Bucket.mo` | Blob store with no caller checks: holding a folder capability *is* the permission. The badge identifies the folder and the access mode (read-only, lease). |
| `Transcoder.mo` | The deputy. It takes two folder capabilities and a file name in each, reads and writes only through them, and keeps its invoice log in a folder of its own. |
| `Alice.mo` | A customer. It opens a folder, delegates a read-only view and a revocable output lease to the transcoder, and revokes the lease after the job. |
| `AclBucket.mo` | The ACL version of the bucket: checks the caller's principal against a member list per folder. |
| `AclTranscoder.mo` | The ACL version of the transcoder: takes paths and accesses them with its own principal. |
| `Mallory.mo` | The attacker. It runs the same two attacks against both versions: stealing Alice's file through the transcoder, and overwriting the transcoder's invoice log. |
| `Parenthetical.mo` | Exercises the call attributes `(with capability = h; attach = [...]; anonymous = b)`. |
| `RawCaller.mo` | Exercises `Prim.callRawWithCaps` against a target that only speaks raw bytes. |
| `Whoami.mo` | A small call target that reports the badge, the number of attached capabilities and the caller. |

The first six form the **confused-deputy demo**: both of Mallory's attacks
succeed against the ACL version and fail against the capability version. See
the [design document](https://github.com/research-ag/ic/blob/caps-prototype/CAPABILITIES.md#confused-deputy-demo)
for the output.

## Building

Build `moc` from this branch (`caps-prototype`), then compile each sample with
the capabilities flag:

```bash
for f in *.mo; do moc --experimental-capabilities "$f" -o "${f%.mo}.wasm"; done
```

Without `--experimental-capabilities`, the capability primitives trap and the
call attributes `capability`, `attach` and `anonymous` are rejected (error
M0212).

## Running the tests

The samples are run by PocketIC tests in research-ag/ic, branch
`caps-prototype`, in
[`rs/capabilities_demo/tests/`](https://github.com/research-ag/ic/tree/caps-prototype/rs/capabilities_demo/tests).
Point `MOTOKO_CAPS_WASM_DIR` at the directory holding the `.wasm` files; the
tests are skipped when it is unset.

| Test | Samples |
| --- | --- |
| `motoko_e2e.rs` | `Bucket`, `Transcoder`, `Alice` |
| `motoko_confused_deputy.rs` | `AclBucket`, `AclTranscoder`, `Mallory`, `Bucket`, `Transcoder`, `Alice` |
| `motoko_parenthetical.rs` | `Parenthetical`, `Whoami` |
| `motoko_raw_caps.rs` | `RawCaller` (with the hand-written `cap_canister.wat` from the ic repository) |

The ic repository's
[`rs/capabilities_demo/README.md`](https://github.com/research-ag/ic/blob/caps-prototype/rs/capabilities_demo/README.md)
has the full instructions, including building `pocket-ic-server`.
