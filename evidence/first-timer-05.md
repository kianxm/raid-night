# First-timer 05 (F04 eggs), phone size 801x413, empty mock profile

Setup: iPhone XR simulator, ViewportSize 801x413, touch. StudioMemoryProfiles on; log "[DataService] loaded ... (glow 0)". Did not read design docs beyond the recipe. Taps by instance_path (pixel taps are known not to register). Tablet pass NOT done (brief limited to ~5 actions at phone size).

## Seconds to reward
- Free-egg card with "Hatch it!" on screen at first screenshot (~3 s after join). Tap, reward popup "COMMON / SOCK MOTH / +2 Glow/s / Free egg: always Common / Nice!" within ~2.5 s. First reward about 5 s (tool-paced, a child likely similar).

## Per screen (phone size)
1. 01-spawn-free-egg: "Hatch your free egg / Odds: Common 100% / Hatch it!". Reads clearly. Right stack at the same time shows "Odds Com 100%", "Buy Egg Free" and "Collect 0 waiting". Buy Egg saying "Free" while the card also says "free egg" is slightly redundant; unclear which one to tap (both hatch?). Minor. Glow counter "0 +0 Glow/s" is crisp.
2. 02-hatched: clear. Rarity banner, name, "+2 Glow/s" (what /s means is not explained), "Nice!" button. Right stack now shows full odds "Com 55% Unc 25% Rare 12% Epic 6% Leg 1.8% Myth 0.2%" and "Buy Egg  Need 150 more". Text in the odds chip is about 7-8 px logical: hard to read for a child; abbreviations Com/Unc/Leg/Myth.
3. 03-after-hatch-collect-hint: banner "Tap Collect to bank your Glow", green Collect "19 waiting". Clear. "Bank" is a word a nine-year-old may not know.
4. 04-buy-too-early: tapped "Buy Egg 150 more". Toast "Need 150 more Glow" appeared under the banner within 0.7 s. Clear why it failed. Toast sits on top of the critter name label and right under the banner; readable. Note: it says "150 more" while Glow is 0 and Collect shows 32 waiting; a child may think Collect is what pays for it, correct but not said. The hint still says Collect, so fine.
5. 05-odds-panel: tapped "Odds" chip. "Egg odds / Every outcome, every time." Lists Common 1-3 Glow/s 55% with all ten names "(10% each)", Uncommon 25%... Readable at the top but dense; "Same tier: every critter equally likely. Com Common, Unc Uncommon, Leg Legendary, Myth Mythic" is a legend a child will skip. "More" pill covers the bottom of the Uncommon row (KNOWN F15). Close glyph looks like "%" (KNOWN F15). "Glow/s" and "equally likely" are not child words.
6. 06-collected-price-50: after Collect, Glow 104, Buy Egg turned yellow "50 Glow". The price went from "150 more" to "50 Glow" with no explanation. Confusing: at 0 Glow it asked for 150, after I collected it was 50. Whichever is the intended onboarding price, the screen shows two different prices for the same button inside 60 s. See 07: the next egg costs 150 ("Need 96 more" with 54 Glow).
7. 07-bought-egg: Snooze Bat popup, "Egg odds: Common 55%" (good, odds shown on roll), Glow 54, "+4 Glow/s". Buy Egg now "Need 96 more" (150 price). Clear, though a new price of 3x with no hint is a surprise.

## Moments not obvious
- Odds panel did not close for me: the Close tap (instance path, twice) did nothing and the panel stayed over the world for the rest of the run, behind the hatch popup (visible as a red sliver top right in 07). Could be my input tool (past evidence says path taps usually work, and Collect/Buy Egg worked), but a child who tapped the "%" close would be stuck the same way. About 40 s with the panel open. Not confirmed as a game bug.
- Banner hint did not change after the first Collect (still Collect/"Tap Buy Egg" hint was not seen because the panel was open); I did not see the "Tap Buy Egg" hint.
- Wait for Glow: from hatch to affordable (Collect 95 waiting at ~70 s, 104 banked) about 70 s of nothing to do at +2 Glow/s. Boring-ish (observation, KNOWN idle wait).
- Price jump 150 -> 50 -> 150 (above).

## Cut off / overlapped / small (801x413)
- Nothing cut off. Odds chip text very small (about 7-8 px). "More" pill covers odds content (known). Toast overlaps the floating critter label (cosmetic). Left stack, thumbstick, jump clear of each other.

## Text a nine-year-old may not follow
"bank your Glow", "Glow/s", "Need 150 more" (more of what, ok with toast), "Com/Unc/Leg/Myth", "Same tier: every critter equally likely", "Every outcome, every time."

## Screenshots (all 801x413, in /Users/kianmalakooti/Code/raid-night/evidence/)
first-timer-05-01-spawn-free-egg.jpg, -02-hatched-sock-moth.jpg, -03-after-hatch-collect-hint.jpg, -04-buy-too-early-need-150.jpg, -05-odds-panel.jpg, -06-collected-price-50-odds-panel-still-open.jpg, -07-bought-egg-snooze-bat-need-96.jpg

Console: no errors beyond "ContentId rbxassetid://203785492 failed: Asset type does not match requested type" x3 (asset id issue, pre-existing).
