# Audit remediation status

Primary repository: Tukei1/Improved_code. Starting application baseline:
475a7aca866079db76ad44bc3ea477977047e662. Authorized workflow: direct main commits,
no PR, GitHub build/test evidence, then physical-device acceptance.

## Implemented in the client containment change

- Remove tracked phone/web service-account asset, its Flutter packaging, OAuth
  minting and direct FCM sender. Keep the existing backend device-logout call.
- Add a repeatable CI credential boundary; redact targeted OTP/token/key logging.
- One local logout path per app, signed-out persistence marker, secure TV session
  deletion and bounded/best-effort remote revoke. Offline settings logout now
  clears locally rather than waiting for a server 200.
- Revoke every active shared playback session on logout, including pending
  preparation; suppress signed-out progress callbacks and prevent late retries
  from resurrecting a decoder. Clear TV preview/cache and account download state.
- Stop TV notification payloads from assigning an account ID. Preserve activation
  polling and validate notification content IDs before navigation.
- Prefer HTTPS and disable auth-data backup in both manifests.
- Report the actual TV API24 dependency floor. Keep the established signed Groovy
  TV project, remove conflicting Kotlin template files, align Java 17, AGP and
  AndroidX multidex with the already verified preview toolchain.
- Do not mark every dated web title as New Release; use Premium instead of a
  misleading Prime entitlement label.
- Refuse to publish a phone download record after failed encryption.
- Extend direct-main checks to shared playback, native JVM tests and phone code.
  Fixture captures may be regenerated for evidence; this is not an approved
  committed golden-drift gate or physical device certification.

## Validation

Application commit `f356d4ba890a4c7c404d32b43768be66e5a169f5` passed both GitHub
workflows: 78 core checks, 63 TV tests (one fixture skip), selected native JVM
tests, app/package analysis and verified debug preview APK. See the
[verification record](CLIENT_CONTAINMENT_VERIFICATION.md) for run/artifact links
and the remaining limits.

## Backend identification

The owner's “aminadev” clarification resolves to the connected aminadev86-alt
account. `aminadev86-alt/romano` contains the Laravel `admin/` backend and TV bridge
routes. It is being used as backend reference, not as the app source of truth.
`PROJECT-GUARD.md` there requires Codex/GitHub execution and GitHub APK builds;
Termux is suspended. No production server change or deployment is included here.
The deployed backend commit and the separate “OWN TV” reference remain unverified.

## Remaining gates / next work

| Audit workstream | Current status |
|---|---|
| R01 cloud credential incident | Current-tree/client containment implemented; IAM revocation, incident review, old binaries/artifacts and coordinated history purge require owner access. See ../security/CLIENT_CREDENTIAL_INCIDENT.md. |
| R02 old-device support | TV floor explicitly API24; API21–23 require a separately maintained compatible stack and support-policy decision. No universal compatibility claim. |
| R03 authenticated backend-controlled playback | Existing engine preserved. Real bearer issuance/restore, full offer/codec/DRM/config mapping and deployed backend baseline still require integration; no fabricated endpoint is enabled. |
| R04 physical compatibility | Device inventory, real decoder/DRM/HDR/audio, 1GiB soak and live API tests not performed. ADB on the owner's Mac is not accessible from this workspace. |
| R05 remote diagnostics | Local bridge/queue/command primitives remain. Production relay, durable replay ledger, consented telemetry transport and support dashboard remain unimplemented/unverified. |
| R06/R07 content lifecycle | Incorrect client newness claim removed; real addition/expiry metadata, ranked rails, scheduler and campaigns remain backend work. |
| R08 profiles/engagement | Independent household profiles, Kids enforcement, cross-client resume reconciliation, recommendation semantics and live episodic policy remain. |
| R09 imagery | Bounded client title-logo rendering and smaller text fallback are implemented on Home/details; see TV_TITLE_ARTWORK.md. Supplying actual per-title logo/backdrop variants, focal metadata, CDN WebP policy and measured device budgets remain. |
| R10 notifications | Privileged client sender removed; server delivery/consent/dedup/deep-link acceptance remains to verify. |
| R11 search | Existing compact/landscape search preserved. True query suggestions, account/profile recents and physical speech acceptance remain. |
| R12 production release | Source toolchain clarified; production package/certificate/version/Firebase/payment/update acceptance is not implied by debug preview. |
| R13 downloads | Encryption failure now rejects publishing the record and targeted key logs removed. Durable transfer queue, protected offline license lifecycle, recovery and complete media/key deletion remain. |
| R14 CI/contracts | Broader direct-main gates passed on the application commit; see verification record. Committed approved goldens and backend API/rate-limit contracts remain. |

This status is deliberately not a claim of full Prime Video parity or a newly
increased audit score. Re-score only after actual source, server and device evidence.
