# blitzzz-hermes

Patch-set repo for the local Hermes fork surface. **No Hermes source lives
here** — this repo only carries the fork-local modifications as scripts and
patch files. The runtime is the managed install (`~/.hermes/hermes-agent`)
with the patch-set applied on top after each `hermes update`.

## Contents

| Path | Purpose |
|---|---|
| `scripts/apply-fork-to-managed.sh` | Apply the active non-spec snapshot onto the managed runtime (`--check` validates a temporary patched clone). It never replays the historical full fork. Run after every `hermes update`. |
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
| `patches/sleek-ui-v100.patch` | UI-only status rule for Hermes v1.0.0 (`ui-tui/src` only, base `2e0157dd93`): Braille water wave, client-side TPS meter, one muted gray, context number turns warn/critical at 80%/95%. Port of the v0.23.2 patch: keeps 1.0's prompt-cache live/cold read-out, and the indicator note follows 1.0's `/statusbar indicator` (1.0 removed `/indicator`). Apply in `~/.hermes/hermes-agent` with `git apply`, then `pnpm run build` in `ui-tui` (Node and pnpm from `~/.hermes/tools`); `hermes update` stashes it, so apply it again after each update. |
| `patches/sleek-ui-v0232.patch` | The same status rule for Hermes v0.23.2; kept for a rollback to that version. It does not apply to v1.0.0 (4 files conflict). |
| `patches/directsdk-allowed-models-20261118.patch` | Adds an `allowed_models` setting to the `claude-subscription-directsdk-experimental` plugin (picker and fallback list narrowed, each pinned id is its own alias, aux model Sonnet 5.5). It is a `diff -ru` against the original plugin directory; apply to `~/.hermes/plugins/...` and each `~/.hermes/profiles/<p>/plugins/...` copy. Config per profile: `plugins.entries.claude-subscription-directsdk-experimental.settings.allowed_models: [fable, opus, sonnet, haiku]`, `model.context_length: 355000`, and `model_overrides.claude-subscription-directsdk-experimental.<id>.context_window: 355000` for every alias, canonical id and `[1m]` route (Hermes matches overrides by the exact id typed). |

## Workflow

```bash
hermes update    # managed -> upstream (wipe local surface)
bash ~/Documents/GitHub/blitzzz-hermes/scripts/apply-fork-to-managed.sh
```

The apply script refuses a dirty managed checkout, then applies the consolidated
snapshot and focused additive patches only when their context still matches upstream. An incompatible delta is
fatal, so the script cannot skip the patch and report a misleading successful
build. It validates the complete exit-session contract before build, executes
the `/quit`, idle Ctrl+C, and session-ID Vitest regressions, rebuilds, and
verifies the compiled bundle before reporting success. `--check` performs the
same executable verification in a dependency-ordered temporary clone. The daily
maintenance watchdog uses that executable verifier instead of marker-only
detection. It never replays
speculative-compression code, so upstream compression, persistent memory, and
`micro_compact` remain fully upstream-owned. After applying it re-syncs the
managed venv and rebuilds the managed TUI dist.

If the managed runtime ever needs the surface back without a full patch
apply: `~/.local/bin/hermes` is a wrapper preferring the managed runtime.

## History

The full fork history (source-code era) is preserved on origin:

- branch `full-fork-v202683`
- tag `full-fork-preclean`
