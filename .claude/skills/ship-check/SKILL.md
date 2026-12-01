---
name: ship-check
description: Prepare the release checklist for the owner. Only the owner starts this.
disable-model-invocation: true
---
# Ship check

1. Confirm every feature in `features.json` has `"passes": true` with evidence, and the latest review has no item scored 0.
2. Run `release-checker`. It writes `release/CHECKLIST.md`.
3. Show the owner the list of things only they can do: publish, set prices, real test purchases, the maturity questionnaire, thumbnails and video, announcements.
4. Stop. Publishing is the owner's action.
