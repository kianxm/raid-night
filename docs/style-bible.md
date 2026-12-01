# Style bible

Every asset follows this page, whatever its source. Where assets come from, and the licence
rules, are in the vault's `Playbook/25 Assets and Art.md`; each asset is tracked in
`assets/LEDGER.md`. The earlier image-generation pipeline was removed on 2026-11-30.

## The look in one line

Chunky, toy-like night critters glowing softly in a dark navy moonlit town.

## World

| Element | Rule |
| --- | --- |
| Base colors | Night navy `#0B1026`, deep indigo `#1B1F3B`, slate `#2E3552` |
| Light | Cool moonlight key from above, warm lamp pools on the ground, neon accents |
| Materials | Matte, toon-shaded, flat colors; no photoreal textures |
| Glow | Each critter has ONE glowing feature in its palette's first color |
| Fog | Light blue-violet fog for depth; rare critters must still pop through it |

## Critters

- **Proportions:** head about 40% of height, big eyes, short stubby limbs, rounded body.
- **Body plan follows the animal** (Kian, 2026-10-28). A crab scuttles, a whale floats, a bat
  hangs; critters are not all upright bipeds. The proportions above apply within each body
  plan. Each critter belongs to one shared plan so rigs and animations are reused: `upright`,
  `quadruped`, `crawler`, `floater`, `flyer` (a rare one-off, like a serpent, is allowed).
  Prompts must name the body plan and its pose, because the style references show an upright
  mouse and will otherwise pull every critter upright.
- **Silhouette:** recognizable as a black shape at phone size. Test by filling it solid black.
- **One idea per critter:** the `look` line in Critters.luau. Do not add extra props.
- **Personality** (Kian, 2026-10-28, D-038). Every critter has a distinct personality expression
  (sleepy, smug, suspicious, grumpy, mischievous and so on) that still reads as cute. Commons are
  simple and cheerful. Rarity raises attitude: Rare and above get more character, such as a
  smirk, a cool stare or an air of mystery. No critter is ever sad, crying, injured or
  frightened. The word is the `personality` field in Critters.luau (one or two words, at most 6
  critters share one, checked by `CritterCatalog.validate`). The base art shows one charming
  expression; it does not change between views.
- **Animation set** (every critter): a **happy idle** in the den (its `idle` line), a **sneaky
  walk** while carried, and a **gotcha pose** when stolen. The critter is always in on the joke:
  never generate or animate a distressed pose (struggling, cowering, crying, hurt).
- **Palette:** from Critters.luau; the first color is the glow.
- **Tier reads from across the map:** glow intensity and particles scale with tier. Common:
  soft glow, no particles. Rare: brighter glow, a few motes. Legendary+: strong glow, trail
  or aura. Secret: unique effect nobody else has.
- **The rarer, the more wow** (Kian, 2026-10-29). Commons and Uncommons stay simple. Rare adds
  one signature flourish; Epic a more elaborate silhouette. Legendary is majestic, with a face
  and head designed for its species (never a generic toy face), a strong glow, aura and motes.
  Mythic is celestial and layered. Secret is otherworldly, unlike any animal, the most
  spectacular critter in the game. Aura and motes share the glow color and do not count as a
  second glowing feature. Legendary and above get a fuller signature design.
- **Mutations are done in-engine**, not as new models: Shiny (sparkle overlay), Moonlit
  (pale blue rim light), Haunted (translucent + green wisps), Golden (gold material swap).
- **Originality:** never resemble an existing character, mascot, brand or franchise.

### Technical budgets (our targets)

| Tier | Triangles | Texture |
| --- | --- | --- |
| Common, Uncommon | up to ~1,500 | 512 px |
| Rare, Epic | up to ~3,000 | 512-1024 px |
| Legendary, Mythic, Secret | up to ~5,000 | 1024 px |

Check Roblox's current mesh import limits before the first import; these targets sit well
under them on purpose, for phone performance with 8 dens of critters on screen.

## UI

Chunky rounded panels, thick outlines, big icons, one accent color per screen (the glow
color of whatever matters most). Numbers huge, labels short. Font: one rounded display font
for numbers and titles, one clean sans for body. Every screen readable at phone size.

## Audio

- **Den breach alarm:** short, urgent, cartoonish siren with a comic "uh-oh" tail. The brand sound.
- **Escape jingle:** 2-3 second sneaky-heist sting that resolves on a bright note.
- **Music:** lo-fi night loop for dens; tenser plucked-strings loop during raids.
- **Critter idles:** tiny, cute, never annoying on loop. Keep them under 1 second.

## Animation briefs

- **denIdle:** happy idle in the den, from the critter's `idle` field in `src/Shared/Data/Critters.luau`.
- **carried:** sneaky walk while carried: tiptoes in the air and glances side to side, in on the
  heist, never struggling.
- **stolen:** a quick gotcha pose in the critter's personality, in on the joke, never sad or scared.

## World kit

The den base, pad, vault door, five traps, plaza and props are the piece ids in
`src/Shared/WorldKit.luau`. Same look as the critters (matte, toon, night navy and slate), one
glow accent per piece, and no glow stronger than a critter's so critters pop. A piece stays
greybox until an approved asset id is filled in.
