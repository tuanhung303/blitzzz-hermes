# blitzzz-hermes

Patch-set repo for the local Hermes fork surface. **No Hermes source lives
here** — this repo only carries the fork-local modifications as scripts and
patch files. The runtime is the managed install (`~/.hermes/hermes-agent`)
with the patch-set applied on top after each `hermes update`.

## Contents

| Path | Purpose |
|---|---|
| `scripts/apply-fork-to-managed.sh` | Apply the sleek-ui patch that fits the managed runtime, then build the TUI (`--check` says which patch fits and changes nothing). It stops before any change when no patch fits. Run after every `hermes update`. |
| `scripts/check-patch-surface.py` | Fail-closed contract check for the durable session ID, exit wiring, source regression test, gateway field, and compiled TUI bundle. |
| `scripts/verify-exit-session-contract.sh` | Execute the `/quit`, idle Ctrl+C, and session-ID regressions, rebuild the candidate TUI, then verify its compiled bundle. |
| `tests/test-session-exit-patch-contract.sh` | Mutation regression suite proving broken exit-session patch legs are rejected. |
| `scripts/reapply-ui-patches.sh` | Inventory the active non-spec snapshot; historical cherry-picks are disabled. |
| `scripts/upstream-sync.sh` | Old rebase pipeline for when this repo was a full fork (kept for reference). |
| `patches/fork-local-v202683.patch` | Archived full-fork export as of v2026.8.3. It is retained for historical recovery only and is never applied by the active workflow. |
| `patches/managed-current-no-spec-20260811.patch` | Active consolidated snapshot of the managed tree after speculative removal; no speculative backend/config/UI wiring is present. |
| `patches/statusline-hide-session-title-20260809.patch` | Focused statusline regression patch: session titles stay in the switcher and never render in the status row. |
| `patches/runtime-budget-20260809.patch` | Global interactive execution-budget prompt plus terminal/process runtime advice and synchronous timeout enforcement. |
| `patches/terminal-bg-probe-20260813.patch` | Terminal background-pixel probe: host-window detection via `windowlist.swift` + a 30s live re-probe the TUI runs from `HERMES_TUI_PROBE_CMD` (no restart when the host theme changes). |
| `patches/context-fallback-fix-20260813.patch` | Fail-closed context read-out: never fall back to the lifetime session total when current occupancy is unknown. |
| `patches/sleek-ui-v100.patch` | UI-only status rule for Hermes v1.0.0 (`ui-tui/src` only, base `2e0157dd93`): Braille water wave, client-side TPS meter, one muted gray, context number turns warn/critical at 80%/95%. Port of the v0.23.2 patch: keeps 1.0's prompt-cache live/cold read-out, and the indicator note follows 1.0's `/statusbar indicator` (1.0 removed `/indicator`). `hermes update` stashes it; `scripts/apply-fork-to-managed.sh` applies it again and builds the TUI. |
| `patches/sleek-ui-v0232.patch` | The same status rule for Hermes v0.23.2; kept for a rollback to that version. It does not apply to v1.0.0 (4 files conflict). |
| `patches/directsdk-allowed-models-20261211.patch` | Adds an `allowed_models` setting to the `claude-subscription-directsdk-experimental` plugin, version 0.5.2 (catalog `53b5b5b5`): picker and fallback list narrowed, each pinned id is its own alias, aux model Sonnet 5.5. It is a `diff -ruN` against the stock plugin directory. `hermes plugins update` replaces the plugin files, so after one, run `patch -p1 < <this patch>` inside `~/.hermes/plugins/claude-subscription-directsdk-experimental` and each `~/.hermes/profiles/<p>/plugins/...` copy, then restart that profile's gateway. Config per profile: `plugins.entries.claude-subscription-directsdk-experimental.settings.allowed_models: [fable, opus, sonnet, haiku]`, `model.context_length: 355000`, and `model_overrides.claude-subscription-directsdk-experimental.<id>.context_window: 355000` for every alias, canonical id and `[1m]` route (Hermes matches overrides by the exact id typed). |
| `patches/directsdk-allowed-models-20261118.patch` | The same patch for plugin 0.3.5 (`6313fad5`), kept for a rollback to that version. Two of its hunks do not apply to 0.5.2. |

## Workflow

```bash
hermes update    # managed -> upstream (the update stashes the sleek-ui patch)
bash ~/Documents/GitHub/blitzzz-hermes/scripts/apply-fork-to-managed.sh
```

The active surface is two patches: the sleek-ui status rule (managed checkout)
and the directsdk `allowed_models` patch (plugin directories under `~/.hermes`,
which `hermes update` does not touch; `hermes plugins update` does, see its row).

The apply script handles the sleek-ui patch. Each `patches/sleek-ui-v*.patch`
is a port to one upstream release, and the script picks the one that applies
to the managed HEAD, so a new port needs only its patch file. It then builds
`ui-tui` with Node and pnpm from `~/.hermes/tools`.

- A tree that is exactly upstream plus one sleek-ui patch: the script says so,
  applies nothing, builds the TUI and exits 0 (`--check` only says so).
- No patch fits (upstream moved): the script exits 1 before any change. Port
  the newest patch to the new release, save it as a new `sleek-ui-v*.patch`,
  and run the script again.
- The tree has any other change, with or without the patch: the script exits 1
  before any change and names the paths. Stash or discard them, then run again.
- A failed TUI build, or no pnpm, exits 1 with the patch applied; a failed
  build prints the end of its log. Fix the cause and run the script again: it
  builds without patching a second time.

The rows above for the exit-session scripts and the 2026-08 patches describe
the retired consolidated snapshot; those patch files are under
`patches/absorbed-20260814/` and the apply script no longer uses them.

If the managed runtime ever needs the surface back without a full patch
apply: `~/.local/bin/hermes` is a wrapper preferring the managed runtime.

## History

The full fork history (source-code era) is preserved on origin:

- branch `full-fork-v202683`
- tag `full-fork-preclean`
