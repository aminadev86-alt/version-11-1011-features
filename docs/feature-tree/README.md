# Feature Tree — Enjogerere provenance and release memory

Every change is recorded with the actual Africa/Kampala timestamp, source commit, reason, changed paths, test evidence, and release status. Do not silently reinterpret a previous status as "verified".

## Baselines

| Feature | Immutable source | Verified scope |
| --- | --- | --- |
| Original TV Prime parity | `26d7b528389123c8a9eace7538590fbf90a35233` | Historical source commit, not physical verification |
| Original Connect branch | `d98f8cdfa3c308bba183d355d8da19f3621fdd11` | Ref matches original PR #6 head, zero-diff comparison |
| Protected production main at lock creation | `57098d2de86becac4d85bd19822ae0cf5778e823` | Reference only |
| Rejected experimental recovery | `repair/prime-parity-connect-20261103` / closed PR #12 | Not authorized for merge |

## Change entry

For each approved change, append a separate dated document using:

```json
{
  "timestamp_eat": "YYYY-MM-DDTHH:mm:ss+03:00",
  "feature_id": "ENJ-<VECTOR>-NNN",
  "reason": "Observed failure and requested correction",
  "source_branch": "full branch name",
  "source_commit": "40 hexadecimal characters",
  "target_branch": "main",
  "environment": "development | staging | production | none",
  "modified_files": [],
  "verification": {
    "static_analysis": "pass | fail | not_run",
    "tests": "pass | fail | not_run",
    "physical_device": "pass | fail | not_run"
  },
  "commit": null,
  "release_status": "proposed | tested | approved | merged | deployed",
  "known_gaps": []
}
```

## Enforcement event

- **2026-11-03 EAT** — `ENJ-INFRA-001`: create immutable-source and per-vector file-scope enforcement on `infra/feature-tree-gates-20261103`. Source `57098d2de86becac4d85bd19822ae0cf5778e823`. Reason: stop unapproved cross-feature merges and backend environment bleed. CI and GitHub branch protection must be verified before calling the policy active.
- **Next administrative gate:** enable a ruleset for `main` requiring PRs, no force pushes/deletion, Code Owner approval, and the `feature-boundary` status check after its first successful PR run. Keep existing functional checks required.
