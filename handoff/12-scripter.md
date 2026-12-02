# 12 scripter: F04 fix round 1 (server and shared)

## What changed
- Price: the server now publishes the Glow the next Buy Egg will really cost (`Economy.eggCost`: 0 for the rescue egg, the onboarding price only while the next step is `buyEgg`, else the den-level price). Server rule and `buyEggPrice` unchanged.
- Refusal: BuyEgg still returns nil, and now also fires a push with a reason.

## Client contract (for the ui-builder)
- Price, two equivalent sources, both server-written:
  - `Net.DenState.eggPrice: number` on every `DenChanged` push and `GetDenState`. 0 = free rescue egg.
  - Player attribute `EggPrice` (number, display only). Set on every den push and on every `OnboardingChanged` (the step moves the price; the onboarding push fires before the next den push), so read it and listen with `player:GetAttributeChangedSignal("EggPrice")`.
  - Stop using `OnboardingController.eggPrice` / `Economy.paidEggPrice` for the label.
- Refusal reason: `Net.Pushes.EggRefused` (RemoteEvent, payload `reason: string`, e.g. "Need 40 more Glow"). Fired only when BuyEgg is refused for lack of Glow, right before the BuyEgg call returns nil. Show it as a toast/line. Rate-limit refusals send nothing.
- The client still sends no arguments.

## Files
- src/Shared/Net.luau (DenState.eggPrice, Pushes.EggRefused)
- src/Shared/Economy.luau (denState takes onboarding, new eggRefusal)
- src/Server/Services/IncomeService.luau, src/Server/Services/DataService.luau
- tests/specs/OnboardingEgg.spec.luau, docs/contracts.md

## Verify
`lune run tests/run.luau` (684 pass), stylua, selene, luau-analyze clean. In Studio: free hatch at 0 Glow, then read `EggPrice` (should be 150, not 50, until Collect); at 100 Glow tap Buy Egg and expect "Need 50 more Glow" on EggRefused.

## Open questions
- DataService's attribute update uses un-accrued `stored` for the rescue check; the next den push corrects it.
- Needs a reviewer pass (Net.luau contract change). Not run in a Studio playtest.

## Review 04 fixes (server)
- IncomeService.buyEgg: buyEgg/hatch reported before the push; push is `pcall(push, player)` with a warn; the `place` step is checked after the push (auto-place runs inside it), still non-throwing.
- docs/contracts.md: egg-price sentence now points to DenState.eggPrice / EggPrice; added `Net.Requests.BuyEgg` row.
- Economy.luau comment corrected (Escrow can move untradeable critters; accepted).
- Deleted unused `HudMath.isRescue` and `OnboardingMath.shownEggPrice` (grep: only their specs used them) plus their specs.
