# Title artwork — owner confirmation, 27 October 2026

Owner confirmed: use each film's title-logo artwork, with smaller text when no logo is available. This implements the earlier R09 imagery method on cinematic Home/focused shelves and Movie/Show Details, retaining the new controls and landscape shell.

Optional metadata: `tv_ui.title_logo_url`, an HTTPS URL for a dedicated transparent PNG/WebP title image. Banner, section and content-detail cache round trips retain it. No new endpoint, movie-logo generation or backend asset deployment is fabricated. The catalogue must supply the actual per-title artwork; existing items without it immediately use the smaller text treatment. Original title casing is preserved, without forced uppercase conversion.

The logo keeps its proportions in a left-aligned slot up to340 logical pixels wide and88 high; decoding uses the existing bounded artwork pipeline. Loading and image failure show text in the same slot. Switching titles resets image ownership immediately; the previous film's logo must not remain behind the next title. Text fallback is24–30px semibold Inter, maximum two lines, replacing the previous48px details heading and oversized Home headings. Accessibility retains the full title even when artwork renders.

GitHub tests cover metadata URL validation, banner/details cache persistence, bounded contain geometry, immediate logo-to-text switching, fallback type size and actual renders at960x540/1280x720. The illustrated title logo in captures is a synthetic fictional test fixture; it is not claimed as a supplied movie asset. No APK compilation or Flutter tests run on this Mac; physical acceptance remains owner pending.
