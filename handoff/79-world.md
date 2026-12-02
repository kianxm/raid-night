# 79 World: F20 critter model probe (dusk_mouse)

Verdict: works. Studio MCP `generate_mesh` made a usable Common critter on the first try.

## Call
generate_mesh, segmentation=none, maxTriangles=1500, size 3x3x3. Prompt: chunky toy-like low-poly cute cheeky
tiny round grey mouse (#5B6478), oversized round ears glowing cyan (#7FE7FF) like nightlights, quadruped on all
fours, big eyes, curious, head ~40% of height, stubby limbs, matte flat toon, no props.
Time: about 4 s (returned a tag, mesh was in Workspace on the next call 4 s later). One call, no async.

## Produced
Model (named after prompt) > Model "body" > MeshPart "body_geom". One MeshPart, no SurfaceAppearance, no scripts.
- MeshId rbxassetid://118597711025506, TextureID rbxassetid://71555397010654 (real asset ids; the texture is a
  baked colour map, so ears glow only as painted cyan, not Neon). Ids are owned by the generating account; not
  verified loadable by other accounts or the live game (not tested, no upload by me).
- Triangles: 1482 (via CreateEditableMeshAsync faces). Under the 1,500 Common budget.
- Raw size 3 x 2.84 x 2.25. Material Plastic, RenderFidelity Automatic.
- Look (screenshot): grey mouse, cyan glowing-looking big ears, pink tail, reads cute, not sad. Rear view taken
  from -Z shows tail, so it faces -Z.

## Kept
ServerStorage.CritterKit.dusk_mouse (Model). PrimaryPart = body.body_geom, anchored. Scaled x0.6 to
2.23 x 1.71 x 2.23 (placeholder Common ball is 1.8 diameter). Pivot bottom centre (0,0,0). Faces -Z.
Note: PrimaryPart is nested one Model deep; CritterView's "largest part" fallback works, but flatten if wanted.
No Glow-named part: CritterView adds tier glow to the PrimaryPart; a Neon "Glow" part or ear overlay would be
needed if the real glow feature should be an engine effect.
Screenshot taken in Studio next to a 1.8 placeholder ball (temporary, removed): mouse reads slightly smaller
and clearly more characterful than the ball. Not saved to disk (tool-results only).

## Persistence
save_place: Saved to Roblox, version 19. Re-inspected after save: model, MeshId and TextureID unchanged.

## Planning 19 critters
~4 s each plus ~1 min of my cleanup per critter; can batch with async=true. Risks: mesh/texture ids tied to the
generating account (verify they load in a published game and for other users before relying on them);
fixed pose only (no rig, animation must be code tweens on the whole model); glow is baked texture;
quality of non-mouse silhouettes and body plans (crawler, floater) is untested; check Roblox terms for
AI-generated asset ownership before publish.
