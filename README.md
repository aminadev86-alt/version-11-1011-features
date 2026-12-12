# Improved_code

Primary repository for Enjogerere TV (`enjogeleletv/`) and phone/web (`flutter code 2/`).
The cinematic history was imported from Tukei1/TV-and-Phone.

Workflow: direct main commits, GitHub client/security/shared/native checks and TV preview APK,
then physical-TV acceptance. No PR is required for this authorized remediation task.

- [Remediation status and external gates](docs/quality/REMEDIATION_STATUS.md)
- [Search implementation](docs/quality/TV_SEARCH_IMPLEMENTATION.md)
- [Architecture and ownership map](PROJECT_CODE_MAP.md)

The bundled TV player requires Android API 24 or newer. This is a dependency floor,
not a claim that every API24+ device or codec has passed acceptance.
The phone application currently requires API25. API21–23 need a separately maintained
compatible stack; changing a manifest number does not create that compatibility.

Build APKs in GitHub Actions. The preview package is separate from production;
source checks and debug signing are not production release approval.
