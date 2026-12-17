# Design Rust APIs around ownership

## Choose a parameter by what the callee does

| Operation | Prefer | Reason |
|---|---|---|
| Inspect a label or bytes | `&str` or `&[u8]` | Callers can pass borrowed views without allocation |
| Inspect a file location | `&Path` | A macOS file name need not be valid UTF-8 |
| Return new display text | `String` | Its owner can keep it after the input disappears |
| Transfer a request to work that may outlive the caller | Owned values such as `PathBuf` and `Vec<u8>` | The worker controls the lifetime |
| Update one model synchronously | `&mut Model` | The compiler checks exclusivity |
| Let multiple workers read a large snapshot | `Arc<Snapshot>` when the contents support thread sharing | Cloning the handle avoids duplicating the contents |

Start with plain values. Derive `Copy` only for values whose moves should leave
the original usable. A live capture session, file grant or cancellation handle
needs an explicit owner. Use a named type for units such as frame counts and
sample rates. Convert at the boundary with `TryFrom` and checked arithmetic.
Preserve the distinction between zero, an absent value and an invalid value.

## Work with the borrow checker

If an edit conflicts with an outstanding borrow, first identify the last use
of the reference. Limit that borrow to a block, extract a small owned value or
split a function into a read step followed by a write step. When transitioning
an optional resource from active to stopped, `Option::take` gives the caller the
handle and leaves the field empty. Test a second stop. It must have no additional
effect.

Clone deliberately at ownership boundaries. Do not clone an entire document
on every keystroke, leak storage to obtain a static lifetime or invent a longer
lifetime for a callback. With `RefCell`, complete the borrow before notifying
observers. A synchronous observer may reenter the caller and trigger a panic.
With shared ownership, draw the strong references and make a back reference
weak when it should not prolong the owner's lifetime.

## Make cleanup observable

Pair acquisition and release with a small owning type when the resource needs
more than a standard library handle. Put infallible fallback cleanup in `Drop`.
Offer explicit `finish` or `close` returning `Result` when a final flush, commit
or device stop can fail. A destructor cannot report that failure reliably. Do
not rely on destructors for recovery after a crash.

Exercise early returns and cancellation with a test adapter that records each
acquisition and release. Verify exactly one release, including a failed start
after the first resource was acquired. Use the
[Rust API Guidelines](https://rust-lang.github.io/api-guidelines/type-safety.html)
when reviewing the public surface.
