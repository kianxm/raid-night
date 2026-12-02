# Handoff 65 - world-builder, F18 step 1 (greybox evidence, kit audit, import probe)

2026-12-01. No game script or place content changed. Full details: `evidence/F18-greybox.md`.

## Done
- Screenshots: `evidence/F18-greybox.jpg` (spawn view, 801x413 device) and `evidence/F18-greybox-overview.jpg` (den rows + plaza). Play stopped.
- Piece table (31 ids: den_base, den_border, pad, pad_locked, den_spawn, den_sign, vault_door, lamp_post, ground, plaza, 9 street props, 5 trap_* pieces, 5 pocket/raid pieces), with sizes, roles and where used: in the evidence file.
- Seam rules (Kit.luau): ServerStorage.WorldKit.<id> first, then assetId, then greybox. Anchor art = child Model "Art" on the placeholder, scaled uniformly to its X/Z footprint, pivot bottom centre, front -Z to the street; placeholder stays gameplay object and turns invisible unless keepAnchor (den_border, den_sign, escape_gate). Decor art is not scaled, author at stud size. Scripts in art are deleted; nothing inside art is read by code.
- Import probe: NO agent path for local .glb/.fbx/.obj (insert_asset needs numeric id; CreateMeshPartAsync with file path fails "Failed to load mesh asset."; PromptImportFile is a dialog). Owner must import via Studio or supply uploaded asset ids.
- Generators: generate_procedural_model works but gave 186 parts for a barrel (too many); generate_mesh works (1 MeshPart); generate_material works. All test output deleted.
- Budget: live Workspace 191 parts, 655 instances, ~58 fps (Den1 at 7 pads). 30-pad computed via WorldKit.mapCost: 851 parts greybox (budget 900), 1249 with art ceilings (budget 1300). Draw calls/triangles not readable by API; needs Shift+F2.

## Findings for step 2/3
- Greybox has no shop stall or next-goal marker on the spawn path; plaza is empty. Add them as Decor/props in step 3 (scripter may need a new piece id in WorldKit.Pieces; contract change -> reviewer).
- Lamp art has no PointLight; check lights stay under mapLights 16.
- Only about 50 parts of headroom with art at ceilings; keep to few meshes and one atlas.

## Next
asset-librarian proposals (generator-first, since import is owner-only) -> producer approves -> owner imports / provides ids -> world-builder templates + remeasure -> playtester -> first-timer.
