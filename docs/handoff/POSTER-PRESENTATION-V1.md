# Final poster controls — phone and TV
Source app: e90b01cf88e739909816f516bc51127663fd6ad0. Featured sections deferred.
Use existing general_setting response. Add key poster_presentation_v1 with a JSON string:
```json
{"schema_version":1,"title_overlays":false,"badges_enabled":true,"vj":{"enabled":false,"platforms":{"phone":true,"tv":true},"screens":{"home":false,"search":false,"details":false,"vj":false,"category":false,"banner":false}},"badges":{"new_episodes":{"enabled":true,"action":"keep","label":"New Episodes","priority":50,"position":"top_right"},"new_series":{"enabled":true,"action":"keep","label":"New Series","priority":30,"position":"top_right"},"new_movie":{"enabled":true,"action":"keep","label":"New Movie","priority":30,"position":"top_right"},"new_season":{"enabled":true,"action":"keep","label":"New Season","priority":40,"position":"top_right"},"age":{"enabled":true,"action":"keep","priority":10,"position":"top_right"}},"content_badges":{"series:42":[{"kind":"new_season","action":"keep","label":"New Season","priority":40,"expires_at":"2030-01-01T00:00:00Z"}]}}
```
The example ID/date are documentation, never seed them as real content.
Explicit poster_badges in content responses overrides settings assignments; phone_badges remains compatible.
Assignments use canonical movie/series IDs, with sub_video_type preferred for mixed category results.
Never infer new content from import/update dates, or infer age from genre. Admin must verify assignments.
Age label is per-content. One badge wins by priority. Expired/invalid expiry ignored.
VJ default off; global enable and screen enable both required. Poster-first fallback VJ seal removed.
No new API routes, auth, payment or download modifications.
Contabo: apply additive admin candidate to exact live source, preserve OTP/mail/catalogue fixes. Verify save/reload, general_setting JSON, IDs, expiry, Kids restrictions, each selected phone/TV screen. Publish immutable source before release build.
