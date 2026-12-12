# Enjogerere Context Lock — all automated contributors

The repository is authoritative. A prior chat, summary, or generated artifact is not evidence that a feature exists or is tested.

1. Before editing, verify Git HEAD, intended base, and the exact `.github/feature-lock.json` source SHA. Stop on a mismatch.
2. Read the existing implementation and `docs/feature-tree/README.md`. Do not regenerate working modules or infer missing code from old conversations.
3. Change only `allowed_paths` declared in the feature lock; if a dependency requires another path, stop and request an amended contract before editing.
4. Preserve the original historical Connect reference `feature/enjogerere-connect-20261101` at `d98f8cdfa3c308bba183d355d8da19f3621fdd11`. Do not merge or mutate it as a side effect.
5. Keep dev, staging and production service identities distinct. No global TV/phone API switching to test Connect without a verified cross-service account contract.
6. No feature mixing. No unrelated changes to player, UI, offline downloads, authentication or media hosting.
7. No automatic merging, branch deletion, force-pushing, APK publishing or deployment. Production is never an implicit target.
8. Provide actual test evidence. Compilation, simulated API tests, and physical hardware verification are different gates.
9. Record every approved change in the Feature Tree with EAT date/time, reason, source SHA, destination, exact paths, result and unresolved risks.
10. On uncertainty: stop, report evidence, and name the smallest safe next step. Never fabricate a fix or a green build.

# Mandatory merge contract

- PR base: `main` only.
- PR branch: `feature/<vector>-<slug>`, `fix/<vector>-<slug>`, `recovery/<vector>-<slug>`, or `infra/<slug>`.
- Vectors: `connect`, `player`, `offline`, `ui`.
- Source SHA: immutable full 40-digit commit, ancestor of proposed change.
- CI: `feature-boundary` required; existing functional checks remain mandatory.
- GitHub branch ruleset must separately prohibit direct pushes and require PR + approver. Workflow files alone cannot enforce server-side branch protection.

Do not replace these instructions with generated boilerplate.
