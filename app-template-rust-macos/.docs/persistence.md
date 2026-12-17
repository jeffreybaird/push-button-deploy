# Local storage and recovery

The starter displays compile-time values and exits. It creates no document
store. Before adding persistence, describe what must survive a relaunch,
who owns each file and what the user can recover after a failed save.

## Choose a location

| Data | Destination and recovery rule |
| --- | --- |
| Small, nonsecret preferences | System defaults. Supply usable values when a key is missing. |
| Private application state | An app-specific directory under Application Support. Version its contents. |
| Regenerable previews | Caches. Assume the system can remove them at any time. |
| User documents | A location the user selects. Preserve the original until replacement succeeds. |
| Credentials | Keychain through a reviewed safe interface. Keep them out of preference files. |

Resolve system directories through a safe platform API. A working directory
can differ between terminal and Finder launches. Keep mutable data outside
the signed app bundle. Use paths as paths throughout the operation. A lossy
display string can name a different file if converted back.

If adopting App Sandbox, ask for the narrowest file access that supports
the task. Use a system panel for selection. A saved path alone cannot
restore a grant. If access must persist, review security-scoped bookmarks,
stale bookmark renewal and balanced access for every exit path. On loss of
access, let the user choose again without discarding unsaved edits.

## Save one revision at a time

Serialize writes to a destination. Remember the document revision being
saved. Stage a complete replacement in an exclusively created temporary
file on the same volume, with appropriate permissions. Check writes, flush
buffered errors and perform any synchronization required by the durability
contract. Use a safe replacement operation that preserves the required
metadata. Atomic visibility alone cannot promise survival across power loss.

Detect external edits before replacing a shared document. Use platform file
coordination where appropriate. If a conflict remains, offer Save As. Clear
the dirty flag only when the saved revision still matches the editor.

## Migrate without destroying the source

Bound input size and validate the version before decoding. Migrate older
formats in a separate copy, verify the result and preserve a recovery path.
Open newer unsupported versions read-only when feasible. Never silently
replace unreadable data with defaults.

Test in temporary directories using truncated input, a future version,
a failed replacement, a missing cache and an edit during save. Reopen the
file after each failure and compare its contents with the last good version.

See [Using the file system effectively](https://developer.apple.com/documentation/foundation/using-the-file-system-effectively).
