# 03 Phone-size playtest recipe (tooling)

Verdict: touch playtest at phone size = PARTIAL (works, but one fixed size; cannot pick 667x375 or 844x390).
Two clients via osascript = NO.

## What works (tested 2026-11-30)
1. Device Simulator must be ON: Studio menu Test > Device Simulator. Check state:
   `osascript -e 'tell application "System Events" to tell process "RobloxStudio" to get value of attribute "AXMenuItemMarkChar" of menu item "Device Simulator" of menu 1 of menu bar item "Test" of menu bar 1'`
   returns a check mark when ON. If not ON, click it:
   `osascript -e 'tell application "System Events" to tell process "RobloxStudio" to click menu item "Device Simulator" of menu 1 of menu bar item "Test" of menu bar 1'`
2. `list_roblox_studios` for the id, then `start_stop_play is_start=true`.
3. On the Client datamodel run execute_luau reading ViewportSize, UserInputService.TouchEnabled, GuiService:GetGuiInset(), PlayerGui:FindFirstChild("TouchGui").
4. `screen_capture` during Play gives the phone-style render (thumbstick bottom left, jump button bottom right).
5. `start_stop_play is_start=false` when done.

## What the default simulated device gives
- Preferred device in Studio prefs: `emulationDevices.preferredDeviceId = iphone_XR` (read with `defaults read com.roblox.RobloxStudio | grep emulationDevices`).
- Client readings: ViewportSize 801x413, TouchEnabled true, KeyboardEnabled true, MouseEnabled true, GuiInset (0,58) top, TouchGui present.
- Short side 413 <= 414, touch on, TouchGui present: counts as "small phone" by the producer's test, landscape 801x413 (about 1.94:1). Close to 844x390 in shape, wider than 667x375.
- Caveat: the viewport equals the Studio viewport pane, so size can change if the window or panels are resized. Always read ViewportSize and record it in the evidence; do not resize panels during a scenario.
- KeyboardEnabled/MouseEnabled stay true (real Mac input still reaches the game). TouchEnabled true makes the game use mobile UI.
- Proof screenshot: `/Users/kianmalakooti/Code/raid-night/evidence/tooling-default-sim-play.jpg` (thumbstick and jump button visible, HUD at phone layout).

## Choosing another device or size: not achieved
- StudioDeviceEmulatorService not reachable from execute_luau (producer finding, confirmed no path).
- Accessibility: the device toolbar (device dropdown) is not in the AX tree. The one AXComboBox at {1464,498} is the Properties search box, not the device list. Test menu Device Simulator is a plain toggle.
- No device or custom-device JSON exists in ~/Library/Roblox, ~/Library/Preferences or ~/Library/Application Support/Roblox. The only setting is the plist key `emulationDevices.preferredDeviceId` (domain com.roblox.RobloxStudio). Custom devices are not stored in any file found.
- UNTESTED idea: quit Studio, back up `~/Library/Preferences/com.roblox.RobloxStudio.plist`, then `defaults write com.roblox.RobloxStudio emulationDevices.preferredDeviceId -string <id>` (other ids unknown; "iphone_XR" is the only one seen). Writing while Studio runs would be overwritten. Not tried because it needs quitting Studio.
- UNTESTED idea: click the toolbar dropdown by screen coordinates. Needs a window screenshot, which shell screencapture cannot take (no permission) and screen_capture does not show Studio chrome.
- To approximate 667x375 or 844x390 without the emulator, a tester can only check UI at 801x413 and reason about scaling. Say so in evidence; do not claim those sizes were tested.

## Two clients
- Test > Add Clients is disabled in Edit and in Play. It is only enabled inside a "Start Test Session" run.
- Clicking Test > Start Test Session via osascript changed nothing observable after 20 s: still one studio in list_roblox_studios, modes Edit only, no second window, no new process. A dialog may be hidden from accessibility; not confirmed.
- Result: no second client via this route. Defer two-player scenarios to the manual end-of-phase test.

## Side observation (not in scope, for the UI owner)
In `tooling-default-sim-play.jpg` the green "Raid" and yellow "Raid log" buttons overlap the "Bag" button at top left (Bag is partly covered), and the tutorial banner overlaps the Glow panel. Worth a ui-builder look at 801x413.

## End state
Studio left in Edit mode, Device Simulator ON (touch confirmed).
