# Client credential containment and owner actions

A Firebase service-account JSON with a nonempty private key was tracked under
`flutter code 2/assets/firebase/firebase_service_account.json`. Client code used
that file to mint FCM OAuth tokens. Do not copy its key into chat, logs, an issue,
a replacement client asset or an APK. Public Firebase app configuration is a
separate concern and is not removed by this fix.

## Repository containment in this change

- Delete the credential from the current tree and exclude its directory from
  Flutter assets. Add an ignore rule and a CI check against credential regressions.
- Remove client-side service-account OAuth and direct privileged FCM sending.
  Preserve the existing `logout_device_sync` backend request. The referenced
  `aminadev86-alt/romano/admin/.../UserController.php` already sends the logout
  notification server-side. Deployment identity remains unverified.
- Redact targeted credential/OTP logs, stop push payloads assigning TV identity,
  revoke local playback on sign-out, and clear local sessions without awaiting
  server availability.

## Still required by the IAM/repository owner

1. In the Google Cloud project used by that service account, open IAM & Admin →
   Service Accounts → the matching account → Keys. Identify the exposed key using
   the credential's `private_key_id` locally; disable/delete that key. Do not test
   the leaked key by authenticating with it.
2. Review IAM roles and relevant audit logs for unauthorized use; restrict the
   replacement server identity to its required privileges. Prefer a managed
   server identity over exporting a replacement private-key file.
3. Confirm production notification sending is server-side, then rebuild/release
   clean phone/web clients. Repository removal cannot remove credentials already
   distributed in old binaries or cached artifacts.
4. Plan a coordinated history/artifact purge across repositories, branches,
   tags, forks and backups. This source commit intentionally does not force-rewrite
   history or delete old artifacts. Rotate/revoke first: rewriting history alone
   never invalidates a copied key.

**Status:** Cloud key revocation, IAM activity review, old binary replacement and
history purge are NOT performed or verified by this repository change. The current
Codex environment has no Google Cloud IAM identity configured. Do not call the
incident resolved until the owner supplies revocation evidence.
