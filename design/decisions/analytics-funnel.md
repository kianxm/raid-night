# Decision: onboarding funnel order, and the unserved `rebirth` event (F14)

Date: 2026-12-01. Recommended by the designer for the producer to decide while the owner is away
(**proposed; owner may overturn**). Answers `evidence/F14-A.md` finding 1 and the `rebirth` gap
it lists under "Not reached". The vault's `Lessons/` folder is still empty, so the playbook notes
below are the only source.

## Question 1: which order the Onboarding funnel uses

### What Roblox does with an out-of-order step
`LogOnboardingFunnelStepEvent` is one-time per player. If a player logs a later step before an
earlier one, Roblox counts the skipped steps as completed, and a repeat of a step already counted
is ignored ([Funnel events](https://create.roblox.com/docs/production/analytics/funnel-events)).
So the dashboard never shows "step 5 before step 4". It shows step 4 as reached by everyone who
reached step 5. The real cost of an out-of-order path is an over-count of the skipped step, not a
broken chart. The question is which order keeps that over-count smallest on the path most players
take.

### The path most players take
`Profile.ONBOARDING_STEPS` and the GDD "First session" table (F02) run hatch → place → collect →
buyEgg → stealHome → raidLogTip. stealHome is the guided steal on the tutorial den at 1:30–3:00,
and it completes FirstSteal through `Analytics.ONBOARDING_FUNNEL`. The raid portal and the first
real async raid come after onboarding. So on the designed path, FirstSteal comes before FirstRaid.

Run A's tester left that path: after the first collect they skipped buyEgg and the guided steal
and went straight to the Raid button. That is the only reason step 5 came before step 4.

### The options against that path
| Option | Designed path (guided steal, then a real raid) | Off path (portal before the guided steal) |
|---|---|---|
| Reorder: FirstRaid 4, FirstSteal 5 | **Wrong.** The guided steal logs step 5, so Roblox counts FirstRaid for every tutorial finisher, including those who never raid. That hides the drop-off this game cares most about | In order |
| FirstRaid logged when the raid ends | In order | Still out of order after a retreat (step 5 with no steal). After an escape it logs the same moment as FirstSteal, so step 5 tells us almost nothing new |
| **Keep as is** (chosen) | In order | Step 4 is over-counted by players who raid before the guided steal and never escape with a critter |
| Log FirstRaid only after FirstSteal | In order | In order, but it needs the player's onboarding state passed into `funnelSteps`: code, not a constant |

### The pick: keep the order and the triggers. No change to code or constants
`Analytics.FUNNELS.Onboarding` stays `Join, FirstHatch, FirstCollect, FirstSteal, FirstRaid`.
FirstRaid still fires when an async raid starts.

Why:
- Note 12 says to track every onboarding step as a funnel, in the order the tutorial teaches it
  (Tizzy's steps follow his tutorial). Note 33 says to log a step when the step actually
  completes. Our order is the F02 tutorial's order.
- Note 51 says low D1 traced to the onboarding funnel means players "never reached the core
  loop". The first real async raid is that core-loop entry, and it is this game's 20%. It must be
  the last step and must not be inflated by tutorial finishers, and reordering would inflate it.
  Logging it at the raid start counts players who found the portal and tried. That is the
  milestone.
- The error that remains sits on an off-design path, and it can be measured. The `onboarding_step`
  custom event (step 5, stealHome) and `raid_ended` (Tier taken) give the true steal counts to
  compare with the funnel's step 4.
- It can be undone. If the dashboard later shows that many players open the portal before the
  guided steal, the fix is to reorder `Analytics.FUNNELS.Onboarding` (a frozen constant, with no
  saved data and no migration). The better fix is a design one: point the Raid button's hint at
  the tutorial den until stealHome is done (note 12: "teach the core loop, then let players
  loose"). Both are post-launch levers. Neither is part of F14.

### The exact change
- `src/Shared/Analytics.luau`: none. `Analytics.spec.luau`: none. It already asserts
  `Join>FirstHatch>FirstCollect>FirstSteal>FirstRaid`.
- `design/ANALYTICS.md` line 23. Replace the onboarding sentence with the text below. The literal
  `Funnels:` must stay, because `Analytics.spec.luau` ends the event table there.

  > Funnels: onboarding (join → first hatch → first collect → first steal → first raid), in the
  > order of the guided first session (GDD "First session", F02). First steal is the guided steal
  > on the tutorial den, or any earlier steal carried home or escaped with. First raid is the first
  > async raid started within 7 days of the first join. A player who opens the raid portal before
  > the guided steal logs first raid first. Roblox then counts first steal as reached (skipped
  > onboarding steps count as completed), so step 4 can over-count. Compare it with the
  > `onboarding_step` stealHome count.

- F14's order check runs on the F02 path. Run B does the guided steal before opening the portal
  and expects steps 1→2→3→4→5 in order. Run A's async-first order is recorded as expected
  off-path behaviour, not a failure.

## Question 2: the `rebirth` event, which no handler serves

### The facts
- The rule is designed (GDD "Rebirth rule"). The pure logic exists (`Economy.canRebirth`,
  `Economy.applyRebirth` with the D-026 lock check). The schema has the `rebirth` event and a
  `Rebirth` Glow sink (`Analytics.luau:268`, `:370`).
- No remote, handler or screen serves rebirth (`IncomeService.luau:90`; `EscrowService.luau:159`
  says to wire the lock "when rebirth is served"). The GDD Screens list has no rebirth button or
  confirm card.
- No feature in `features.json` builds it. It is not in the GDD's "Cut until after launch" list
  either, and "Launch scope: In" says everything in `features.json`. So rebirth is designed but
  belongs to no feature.

### Where serving rebirth goes: a new feature, F25, before launch (not F23, not cut)
- **Not F23.** F23's done_when says the event is "data only… without new code". Rebirth needs a
  remote in `Net.luau` (a contract change and a reviewer pass), a server handler that writes the
  save, the escrow lock, and a confirm screen.
- **Not cut.** The first rebirth is the GDD's day-28 return reason, and F17's acceptance
  includes "0 stuck at max level". Without rebirth, den level 50 is the end of the game. Note 22
  asks for "progression that takes weeks: upgrades, rebirths". Note 90 lists a game that can be
  finished as a mistake. Note 21's checklist treats the rebirth rule as part of the economy.
- **Before launch (Gate D), after F17.** Median eligibility is day 20–27, but a Mew holder or a
  VIP with `vipBoostsOffline` gets there several days sooner (GDD event EV and "For the owner").
  The handler resets Glow and den level on a live save and must refuse while any critter is in
  escrow ("Never lose a critter"). Shipping that as a hot update to a live game is riskier than
  testing it in the test game first (note 90: don't launch with bugs). The scope is small,
  because the pure logic and its specs already exist.

Proposed entry, placed after F17 in `features.json` (the producer adds it):

```json
{
  "id": "F25",
  "title": "Rebirth: button, confirm card and server handler",
  "state": "todo",
  "done_when": "At den level 50 with a Legendary-or-better critter, a Rebirth button appears and opens a confirm card that lists in plain words what resets and what is kept, at phone size; confirming rebirths exactly once on the server through Economy.applyRebirth, refused while any critter is carried or in an open escrow (D-026), and refused for an ineligible player or a repeated request; Glow and den level reset, critters and gear are kept, and the +50% multiplier and extra vault slot apply and survive a rejoin; the rebirth event (count, days since join) and the Rebirth Glow sink are logged once per rebirth.",
  "prior_evidence": "Pure logic and Lune specs exist (Economy.canRebirth, applyRebirth with the lock check); no remote, handler or screen. design/decisions/analytics-funnel.md.",
  "passes": false
}
```

The GDD Screens line also needs "rebirth button and confirm card". That is a designer edit made
when F25 is added.

### Can F14 pass with `rebirth` unverified? Yes, but only under these conditions
F14's done_when stays as written. A rebirth cannot happen in this build, so there is no right
moment for that event to fire. F14 passes with that one event deferred only if all four of these
hold:
1. F25 exists in `features.json` with `passes: false`, and its done_when carries the `rebirth`
   event and the Rebirth sink. The gap then sits on a failing feature and is not lost.
2. F14's evidence names `rebirth` as "not reachable: rebirth not served (IncomeService.luau:90);
   verification moved to F25", and the Lune spec still covers its schema and encoding.
3. `DECISIONS.md` records the move.
4. The exception covers `rebirth` only. Every other event in `ANALYTICS.md` can be reached in this
   build and still needs run B: `critter_placed` by a manual place, `raid_log_opened`,
   `revenge_started`, `notification_*`, `optin_*`, `purchase`.

If F25 is not added, F14 stays failing. Passing it then would hide the gap.

## Playbook notes cited
12 (funnel per onboarding step in tutorial order; milestones in a funnel; teach the loop, then let
players loose), 21 (rebirth rule checklist; funnel step per milestone; rebirth tunable live),
22 (progression that takes weeks, including rebirths), 33 (log steps when they complete; rebirth
pattern; analytics after the state change), 34 (funnel events verified in a published game),
51 (D1 ↔ onboarding funnel = reached the core loop), 90 (finishable game; don't launch with
bugs). Roblox: [Funnel events](https://create.roblox.com/docs/production/analytics/funnel-events)
(skipped onboarding steps count as completed; repeats ignored).
