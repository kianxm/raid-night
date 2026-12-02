# F06 multi-client feasibility (2026-12-01)

Result: not run: two clients can't be started by an agent.

Studio was in Edit mode (get_studio_state: "Current Studio Mode: Edit; Available DataModels: Edit").

| Route | Result |
|---|---|
| `start_stop_play` | Schema is only `is_start` + `studio_id`. No player-count, client-count or server option, so it can only start a single-client Play. Not started (not useful for this check). |
| `list_plugin_actions` | Full toggle list returned. No "Clients and Servers", "Add Clients", "Local Server" or test-players entry. Closest is `Feature/PlayerEmulation/Toggle` ("Player Emulator"), which is not a multi-client test. |
| `execute_luau` (Edit) with StudioTestService | `StudioTestService` exists. Members found: `ExecutePlayModeAsync`, `ExecuteRunModeAsync`. Not valid members: `ExecuteMultiClientAsync` ("ExecuteMultiClientAsync is not a valid member of StudioTestService"), `StartMultiClient`, `ExecuteServerAndClientsAsync`. |
| `execute_luau` (Edit) with TestService | `TestService.Run` exists; `StartClients` is not a valid member of TestService. Nothing starts extra clients. |
| Keyboard shortcut via `user_keyboard_input` (F7) | Error: "Client datamodel is not available in Edit mode". The tool only accepts `datamodel_type: Client`, so it cannot drive Studio's menus or shortcuts from Edit mode. |

Per-client control: not testable. `execute_luau` offers datamodel types Edit/Client/Server (one Client only) and `user_keyboard_input` is Client-only with no client selector, so even if two clients existed there is no documented way to address them separately.

Not done: no steal scenarios (8-11), no F05 carried-critter live check. `passes` untouched; `src/` untouched.
