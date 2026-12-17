# Privacy, permissions and secrets

The starter shows a package name, version and target architecture locally.
Its build script writes a minimal `Info.plist` and signs the app ad hoc.
It sets up no protected resource access, credential store or telemetry.
Keep launch free of prompts for features the user hasn't chosen.

## Review the data flow first

For each new feature, list the data it reads, the purpose, the recipients,
the storage location and the deletion event. Include temporary files,
previews, exports, diagnostics and data retained by libraries. Remove fields
the feature can do without. For example, importing one selected document
shouldn't require indexing its parent folder or saving a history of paths.

Treat macOS authorization and the person's choice to perform an operation
as separate decisions. A previous grant doesn't initiate a new import.
Present the scope and destination before acting. If a choice changes while
a prompt is open, discard the outdated continuation.

## Model permission outcomes

| Outcome | Response |
| --- | --- |
| Undetermined | Explain the specific benefit at the point of use and request only the needed access. |
| Granted | Recheck the pending action and selected resource before using the grant. |
| Denied or restricted | Leave unrelated tasks usable. Offer applicable recovery steps without repeating prompts. |
| Revoked during use | Stop dependent work, release resources and explain what was saved or discarded. |

Check the selected API's requirements for each supported macOS version.
A usage description explains intent. An entitlement enables a capability
under a particular signing configuration. Neither establishes user consent.
If required, include accurate purpose strings in the generated bundle before
signing and verify the built artifact. Review sandbox scope, privacy manifest
requirements and distribution disclosures when the data flow changes.

## Handle credentials and validate boundaries

Use a reviewed safe interface to [Keychain services](https://developer.apple.com/documentation/security/keychain-services)
for small secrets. Scope items to the intended account and service. Handle
a locked keychain or canceled prompt without falling back to plaintext.
On sign-out, invalidate active operations and remove the intended account's
credentials without disturbing another account.

Exercise denial, cancellation and revocation using a controllable permission
provider. On a Mac, verify the actual prompt and behavior after relaunch with
the intended bundle identity. Use synthetic sensitive strings and check that
they stay out of logs, crash attachments and exported troubleshooting data.

Consult Apple's [privacy design guidance](https://developer.apple.com/design/human-interface-guidelines/privacy).
