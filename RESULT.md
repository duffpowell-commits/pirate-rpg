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
