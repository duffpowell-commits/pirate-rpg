# Salt & Articles — title-page assembly

**State: local candidate, headless PASS; drawn/visual evidence BLOCKED. Not pushed, reviewed, merged, or published.**

## Scope contract

Torque dispatch, Dec 19, 2026; Duff's locked design `pirate-title-page-design-2026-12-18.md`.
Authorized playable parent: `3bf9fc3661c327bb7a6f06e851cecea407828dd2` (tree `b101a44a4fd0af266bfc56f17ffa616fcf6a84bd`).
Proposed review branch: `codex/salt-and-articles-title`, based on the authorized playable head, not README-only main. Existing PR #1 untouched.
Source archive: SHA-256 `ffe43bdb1be37693f5e45b1e8d1b39f8a242a5febce4b15af0a49391720572f7`; extracted tracked tree matched the GitHub parent exactly.

## Implemented

- Preserved the canonical studio splash; removed the obsolete first-run intro scene/script and direct startup now enters Title.
- Pinned lantern-free Gemini JPEG, identical to Drive: 920,347 bytes, SHA-256 `32f10d87c141e94e155ff23845d207e31a67bccf51975a501d39379d873dec59`. Original bytes are unchanged. Runtime polygon masking exposes the existing live 3D diorama behind the sign, rather than using the baked background as a static title.
- Retained the existing ship model geometry; added warm dusk lighting, sky and subtle camera drift. Compatibility renderer. No new asset packs or character work.
- Responsive New Game / Continue / Settings plank buttons; Continue visible but disabled without a save. Existing campaign and route handlers preserved. Existing studio mark, build version beneath it, and development version-tap debug route retained. Bug report moved into the title's Settings sheet.
- Repo, internal project name, save path, harness target, export and publication configuration remain unchanged.
- Updated existing autoplay and campaign Continue selectors; added a red/green regression and drawn title probes for 844×390 and 390×844. Runtime mask edge quality and actual composition await drawn visual review.

## Evidence

Godot 4.8.stable.official.6b1d9928d. Import succeeded. New regression on original checkout failed at the seven expected intro/menu/banner assertions. Final `tools/test.sh`: SCRIPTS OK; ALL PASS (40); TESTS PASS; code hash `b02b11eee6aaff09a082e2c8a9d73c5abdd0c946`.
`tools/autoplay.sh`: attempted, exit 1 before rendering because xvfb-run is absent. Two Xorg dummy attempts also failed because the executor disallows UNIX display sockets. This is an environment blocker, not a drawn PASS. No stills, build artifacts, or CI verdict claimed.

## Next gate

Apply the binary-safe Git patch to a writable render-capable clone of the exact parent. Run `godot --headless --path . --import`, `tools/test.sh`, and `tools/autoplay.sh`. Inspect the actual `flow_title.png` and the 844×390 / 390×844 title stills under pirate-m1, confirm the masked edges, ship visibility, title readability, and the menu. Fix visual defects before review if needed. Then push the isolated branch only; open a private draft PR targeting the playable line. Report the remote exact head and CI artifacts to Torque and Duff; Claude cross-reviews exact head. No merge or publication until approved.

---

## Dec 19 visual revision — title ship from Quaternius

Duff approved the exact painted sign, rejected the placeholder ship and mostly-hidden landscape backdrop, and requested a finished pack ship on the same private draft PR #2. Parent of this revision: GitHub `52aea2da4c29aa5cc17007257c91461a4e55ac83` (tree `b9293945ccc451d62613c9c6ef69fbcf4d96df98`). The original banner and cutout pixels are unchanged. Other gameplay, saves, settings, splash, brand, rules, build and publication pathways are unchanged.

- Title-only Quaternius Pirate Kit Ship_Large (20,636 triangles), CC0 license note in `assets/title_ship/LICENSE-SOURCE-NOTE.txt`. Source glTF SHA-256 `7f4acd7490bbc3c1ceac9d6a5e0fa9006449884ca148fade96bba7e35eede2e1`. Runtime glTF changes only image reference to provided shared atlas, with all buffer/geometry/accessors unchanged. Atlas bytes SHA-256 `a538d23f834ab4233d871cb9688f98ff574fc31b00e4dd99b9b42750f577ede4`.
- Custom timber/cloth finish in model space, one compressed colour atlas, warm directional key and cool rim, low amber sunset light, moving dusk sea with small glints, hull contact shading and haze. No mesh changes outside title. No new pack dependency in campaign.
- Portrait: sign above a distinct full-width ship slot; menus below. Landscape: sign left, ship right, menus beneath. The live perspective camera's drift preserves the full imported AABB in its reserved frame, not just a guessed center point.
- Headless new regression red on original (missing pack mesh, missing projection proof), then green. Added drawn test proving projected ship bounds do not overlap the approved sign or any menu target. Local headless geometry probe at logical equivalents of 844×390, 390×844 and 1280×720 showed full ship bounds in intended slots. Actual artwork still requires hosted real-render evidence and Duff's inspection. No visual PASS claimed locally.
- Same private CI route explicitly authorized by Torque; no merge/publication. Fresh Claude independent cross-review and Duff visual call required on new exact head. The original first-pass result above is historical.

---

## Dec 19/20 — Duff's material-only weathering pass

Scope from Torque: ship weathering only, after reviewed render candidate GitHub `362ddbf1680c9b34706fdbd2fb6aaaded6ae9cc3` (tree `04602439dcb3e43923e0462af907f4e011165855`). Approved sign, ship geometry and atlas, framing, camera drift, dusk lights, water/sky, menu, campaign and rule/publish files remain byte-for-byte unchanged from that parent. No asset replacement or new dependency. This revision changes only `assets/title_ship/ship_finish.gdshader` and this report.

- Remap the four Quaternius timber swatches to distinct muted brown/driftwood values for the existing amber key. Directional irregular grain, dark fibres, broad salt staining and lower-hull wear, with matte specular response. Remap original red and white swatches to faded brick-red and warm worn canvas; preserve stripe positions and silhouette, with uneven sun fading, mottling, weave and a matte cloth finish. Muted rope/fittings. No geometry, camera or water changes.
- Verified all 20,636 glTF triangles are confined to one atlas swatch; specific cloth and four timber swatches resolve from original UVs. Original banner remains SHA-256 `32f10d87c141e94e155ff23845d207e31a67bccf51975a501d39379d873dec59`; mesh and atlas unchanged.
- Godot 4.8-stable: import succeeded; local `tools/test.sh` SCRIPTS OK / ALL PASS (40) / TESTS PASS. Headless tests validate existing phone/layout/campaign regressions but do not establish shader appearance. Hosted drawn checks and actual new stills will establish shader compile/runtime and composition; Duff decides visual quality, Claude independently reviews the exact head.
- Same private draft PR #2, no merge/publication or protected-rule edits. Earlier stills and cross-review are historical.
