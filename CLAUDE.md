# Rules for this repo (Igor's, from Bug Restorers — read docs/lessons-from-bug-restorers.md)

- Never draw art in code: no shapes as art, no SF Symbols, no emoji. All pictures come from `Resources/Art` (Gemini). Missing art → write a Gemini prompt for Igor.
- Nothing wider than the screen, 16 pt margins, no "…", text ≥ 12 pt, fixed widths for numbers/buttons.
- No system Alert / Menu / confirmationDialog / List / NavigationStack. Own popups only. Fade transitions only.
- Grey out what is unavailable, never hide it.
- Check every screen on SE / iPhone / Pro Max / iPad (CI mode `screens`, sizes `phone,se,promax,ipad`).
- Privacy manifest: NSPrivacyTracking=false and NO NSPrivacyTrackingDomains key. iPhone-only target.
- Raw Gemini art only in the private repo AI-arts (`pandafalls/raw`); this repo is public.
