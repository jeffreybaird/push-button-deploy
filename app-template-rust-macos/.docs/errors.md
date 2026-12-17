# Errors, cancellation and recovery

An error type should tell its caller which action is possible. Use `Option` for
ordinary absence, `Result<T, E>` for failed operations, and a distinct outcome
for a user cancelling a panel. Treat an invalid value from a file, process,
network or operating system as expected input. Preserve the original error for
diagnosis and map it to a safe, actionable message at the UI boundary.

## Example of a pure validation boundary

```rust
use std::num::NonZeroU32;

#[derive(Debug, PartialEq, Eq)]
enum RateError {
    InvalidNumber,
    Zero,
}

fn parse_rate(text: &str) -> Result<NonZeroU32, RateError> {
    let value = text.trim().parse().map_err(|_| RateError::InvalidNumber)?;
    NonZeroU32::new(value).ok_or(RateError::Zero)
}
```

This parser guarantees a positive number that fits in a `u32`. Hardware support
is a separate check against the selected device. Test whitespace, zero, a
negative sign, overflow, letters and a supported value. Keep partially entered
text editable. Explain the constraint when the user tries to apply it.

## Choose the recovery based on the cause

| Outcome | App behavior | Regression check |
|---|---|---|
| The user cancels Save | Restore focus and retain edits | No file write and no error alert |
| Access is denied | Explain what needs access and offer a different destination | No repeated permission prompt |
| The disk fills up | Preserve the previous file and offer retry or Save As | Inject a write or flush failure |
| A device disappears | Stop the affected operation and expose what was saved | No success indication for an incomplete file |
| A worker terminates unexpectedly | Clear busy state and report a failed operation | A subsequent attempt can start |

Prefer `?` to nested matches when the caller can handle the same error. Preserve
source errors using `std::error::Error::source` or an existing error library.
Avoid matching on human-readable OS error text. Never display a raw debug
dump, private path or provider response.

Use an assertion only for a documented invariant that a caller cannot violate.
The starter expects the process entry point to run on the main thread. That
reason does not justify `unwrap` on user data or a callback arriving on an
unknown queue. Do not panic across a native callback. Validate its input, return
the documented failure signal through the safe binding and surface the problem
through ordinary application state.
