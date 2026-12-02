# 43 Studio mirror sync (stopgap, files to Studio, one way)

Studio 3ed7ad57-5b6d-4781-8ed4-93ff6e39c4a1, Edit mode. Check: byte length plus polynomial hash
(h = (h*31 + byte) mod 4294967291), computed the same way in Python (files) and Luau (Source).

Scripts checked: 88 (all `.luau` under `src/`; no `init.luau` files exist). Missing in Studio: 0. Studio scripts
with no file: 0. Class mismatches: 0. Non-script, non-Folder objects under the three roots: 0.

## Changed
| Studio script | Before (len/hash) | File (len/hash) | After |
|---|---|---|---|
| StarterPlayerScripts.Client.Raid.RaidApi | 9583/2669987259 | 9000/2880563772 | 9000/2880563772 match |
| StarterPlayerScripts.Client.Controllers.RaidLogController | 23892/1625038778 | 21857/2626482678 | 21857/2626482678 match |

The other 86 matched on the first pass and were not touched.

## Final check
All 88 match: 86 from the full scan plus the 2 rewritten scripts re-hashed after writing.
Place saved with `save_place` (Saved to Roblox, version 3; not published).

## Notes
- Written with a long-bracket string (`[=====[`); neither file contains `]=`.
- No repo file changed, so no commit.
