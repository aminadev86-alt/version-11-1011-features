# Client containment verification

Application commit: `f356d4ba890a4c7c404d32b43768be66e5a169f5`.
Repository: `Tukei1/Improved_code`, direct `main`, no PR.

## GitHub evidence

- [Playback checks](https://github.com/Tukei1/Improved_code/actions/runs/40059703038)
- [TV verification and preview](https://github.com/Tukei1/Improved_code/actions/runs/40059703093)

The credential boundary, standalone playback state/lifecycle checks, shared
widget tests, shared analysis, full TV regression suite, TV analysis and phone
analysis passed their workflow steps. Phone analysis reports 59 advisory findings;
passing analysis does not mean an empty advisory backlog.

The playback workflow completed successfully, including 78 standalone core
checks, the isolated Android probe build, and the selected HttpsDataSource and
ExoPlayerEventListener JVM tests. All 11 selected JVM tests passed. Shared analysis reports 2 advisory findings,
TV analysis 127 before formatting (156 in the formatted preview workspace), and
phone analysis 59; no analyzer errors were reported.

The preview workflow also completed successfully: **63 TV tests passed**, with
one producer-fixture test skipped. APK package, signature, TV launcher, landscape,
ARM32/ARM64 and bundled fonts/license verification passed. This is a debug
preview, not a production-signed release.

[Download TV preview artifact](https://github.com/Tukei1/Improved_code/actions/runs/40059703093/artifacts/12546744098).
The ZIP includes the APK, badging, signature report, APK SHA-256, build identity
and physical-device checklist. ZIP SHA-256 (not the APK checksum):
`5830587382c60588227446a2f9736dacb43745ccb099c1dc1b3f7c6bf2821c0a`.

[Flutter capture evidence](https://github.com/Tukei1/Improved_code/actions/runs/40059703093/artifacts/12546094626)
and [reviewed source](https://github.com/Tukei1/Improved_code/actions/runs/40059703093/artifacts/12546731807)
are separate artifacts from the same application commit.

## Limits

This is client build and regression evidence. It does not establish production
backend deployment, service-account key revocation, DRM/codec support on every
device, physical-TV acceptance, or full Prime Video parity. Fixture captures use
test content and regenerated goldens; they are not a live catalogue or approved
visual regression baseline. Production signing and package identity are separate
release gates. The preview uses an isolated debug package and signing identity.

See [remediation status](REMEDIATION_STATUS.md) for open workstreams and
[credential incident](../security/CLIENT_CREDENTIAL_INCIDENT.md) for required IAM
owner actions. The exposed credential remains in historical commits until a
separately coordinated purge; current-tree removal cannot revoke it.
