# Optional network services

The starter makes no service calls and ships no HTTP client. Adding an
integration changes which data leaves the Mac. Define the user action,
destination, permitted fields and offline experience before introducing
a dependency. Keep local tasks available during an outage.

## Limit the client contract

Put transport details behind a small interface that returns a domain
`Result`. A window requesting the status of an export needs its state and
a useful recovery action. It has no reason to know about headers or parse
provider messages. Keep requests off the main thread and associate every
completion with the active account and operation.

Use HTTPS with normal certificate and hostname verification. Restrict
destinations to the intended origins. Reject unexpected redirects before
sending credentials or content. Keep tokens out of URLs and logs. Never
embed a shared service secret in a desktop binary. Use a reviewed
per-user authorization flow when authentication is required.

Bound connection time, total elapsed time, concurrent requests and decoded
response bytes. Check the response type and shape before using it. Treat
missing fields, excessive nesting and impossible values as invalid input.
Cancel work when a user signs out and ignore late replies from that session.

## Handle uncertain results

Imagine a request that creates an export. The connection drops after the
server receives the body. The app cannot infer whether the export exists
from the timeout alone.

- If the service supports idempotency keys, assign one per logical export.
  Reuse it with the same account and payload for retries within the
  provider's documented window. An edited request is a new operation.
- Otherwise, look up the original operation if possible. If its status
  remains unknown, explain the duplication risk before another submission.
- For retryable reads, cap attempts and elapsed time. Add jitter to backoff
  and respect applicable `Retry-After` instructions. If the requested delay
  exceeds the budget, return control to the user.

A durable offline queue needs explicit retention, cancellation and account
isolation. Show whether a request is pending or confirmed. Avoid silently
replaying old work on a different account.

## Verify without a live provider

Use fixture responses, a fake clock and a scripted transport. Exercise
offline startup, redirect rejection, malformed data, rate limits and a
lost acknowledgement. Assert request counts, reused keys and final UI state.
Check that sign-out prevents further retries.

See [HTTP idempotency semantics](https://www.rfc-editor.org/rfc/rfc9110.html#section-9.2.2)
and the [privacy guide](privacy.md).
