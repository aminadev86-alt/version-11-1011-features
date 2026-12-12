# Owner requirement: NO authentic artistic logo, NO customer-visible title
**Effective decision:** 17 Nov 2026. Supersedes earlier allowed-generated-logo/lettering fallback policies.

**Required strict state (server must implement before claiming compliance):** An authentic uploaded or strictly matched official title logo, verified for image bytes, MIME, ownership/identity and delivery. A generated typographic picture, generic poster, broken URL, or merely returning HTTP 200 from a synthesized designed-title endpoint **does not count**. Pending/failed/missing title art = NOT DISPLAYABLE anywhere, with idempotent Admin artwork-quality issue enqueued immediately and auto-resolved after successful correction. Preserve hidden content in Admin and all existing metadata/playback IDs.

**TV defence-in-depth (this branch):** `TvTileMetadata.hiddenByArtworkGate` reads authoritative server `artwork_ready:false`; SectionList/SectionBanner/Search/ContentDetail deserializers discard those entries from presentation and caches. Does not probe remote URLs or create network bursts on TVs. Legacy responses with absent flag are *not* hidden to avoid accidentally wiping the entire catalogue before backend implementation. **This is a transition mechanism, not final strict enforcement.** The backend must filter all query routes, protect direct links, supply the field for all titles, and notify Admin.

**Current server-side task:** `Tukei1/enjogerere-operations/tasks/TV-AUTHENTIC-TITLE-ARTWORK-ENFORCEMENT-20261117.md`. No stage/production execution verified here; an operations task does not itself send any Admin alert.

**UI:** Settings/Profile must contain no literal metadata-provider name. Details/content badges display only verified numeric star ratings and genuine age certificates; no placeholder NR or source name.

**CI/release gate:** Test all surface types including cast filmography and Watchlist; verify missing art emits exactly one Admin alert, and no suppressed item appears in remote/cached/paginated API results. Verify successful upload restores appearance and resolves the alert. Preserve existing 30MiB decode/128MiB disk envelopes. Do not deploy until explicit owner authorization.
