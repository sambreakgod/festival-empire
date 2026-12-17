# Festival Empire · Phase 1

Build and run an evening at Clover Field, a single 22 × 14 test site. This is a desktop, offline Godot 4.3 stable project using GDScript and the Compatibility renderer. No add-ons or external services are required.

## Play

Import `project.godot` in **Godot 4.3 stable** and press F5. Alternatively, from the repository root, with the Godot 4.3 executable on your path as `godot`, run

```sh
godot --headless --import
godot
```

1. Choose **Starter site** or click the layout selector for **Empty field**. New game gives you £4,000. The starter site spends £1,890 of it on construction. Sandbox keeps unlimited funds and still reports nominal costs.
2. On an empty field, place an entrance and stage. Drag a continuous path between any edges of both. Place food, water and toilets beside the path. Visitors approach from the path and stay on it. Only orthogonal connections count. You can also sell any part of the starter layout for full cost.
3. In **Lineup**, select a time and pick an artist. Set the ticket price with − and +. Fees are paid immediately. Remove an act with × for a full refund before opening.
4. **Open gates** starts a 90-second evening. All 50 visitors arrive over roughly eight seconds. Watch them move, follow the service counts and listen to each booked genre. Empty sets are quiet intermissions. Use **End event** to finish early or wait for 21:00.
5. Check net cash change, then plan another evening on the same grounds. Construction appears in the event when purchased. The lineup resets. Save during planning and load from the main menu. One manual save per mode is replaced on each save, so save before leaving.

| Control | Action |
| --- | --- |
| Left click | Place selected item or sell under cursor |
| Drag left | Paint paths or sell multiple items |
| R or Rotate | Turn the next structure 90° |
| Right click | Clear active tool |
| WASD or middle drag | Pan |
| Wheel or − / + below map | Zoom |
| Music on / off | Toggle live set music |

## Verify

Use the standard editor binary from the project root. The last command runs deterministic tests and exits nonzero on check failures. Inspect output for engine errors as well.

```sh
godot --version
godot --headless --import
godot --headless --quit-after 120
godot --headless --script tests/run.gd
```

Checks cover all nine footprints and rotations, collisions, refunds, funds, bookings, unreachable destinations, movement on paths, service use, ticket limits, ledger reconciliation, repeat events, save round trips, UI flow and audio state. Tests use only `user://phase1-test-only.save`. Player saves are versioned `user://company.save` and `user://sandbox.save`.

## Implementation boundaries

- The simulation in `scripts/game.gd` runs fixed steps. Company money is tracked as integer pence in `ledger.gd`. Site occupancy, paths, the event clock and schedule, visitors, save validation and music live in separate modules. Rendering and input in `world.gd` use the model without owning its state. The menu and HUD use model signals.
- Catalog keys are stable IDs. JSON prices are pence and dimensions are tiles. Each building uses a same-key PNG. Include `data/*.json` as non-resource files if making an export. The event and visitor IDs are local to the site and event respectively.
- One evening programme serves the site. One entrance component with stage access is selected at opening, preferring more reachable service and stage positions. Connected stages share the bill. The crowd can gather by a stage even during breaks. All guests pay the selected price. Pricing and lineup do not model demand yet.
- Only hunger, thirst and toilet needs are active. Meals cost £8, water and toilet visits are free. Guests can share path space. Bins, generators and camping are placeable fixtures only. Construction and saving are planning-only.
- Future scope includes queues, budgets, tastes, staffing, service networks, advanced scheduling, multiple festivals, weather, ratings, modular building and positional audio. The prototype makes no claim about crowd sizes beyond 50 or save compatibility with future versions.

## Asset provenance

All PNGs and WAVs under `assets/` are original placeholders made for this project. The pixel sprites use a shared palette. The three four-bar music sketches use synthesized oscillators, percussion noise and original note patterns. No samples, third-party art, branding or performers were imported. No separate redistribution licence is granted for these project assets. The UI uses Godot's built-in fallback font under its bundled terms.
