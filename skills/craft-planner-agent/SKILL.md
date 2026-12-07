---
name: craft-planner-agent
description: Path of Exile 2 (PoE2) optimal crafting planner powered by the local craft-planner-agent MDP solver, embedded 55-class PoE2 affix database, TTL-cached poe.ninja pricing, and interactive HTML / local Web Equipment State Cabin. Use whenever the user sends a PoE2 item screenshot, pastes Ctrl+C item text, or asks for the lowest-cost crafting plan.
---

# Craft Planner Agent (`craft-planner-agent`) Workflow

You are orchestrating a **local exact MDP crafting solver** via the `craft-planner-agent` MCP server.
**Core division of responsibility**:
- **You (AI)**: Read item screenshots / user intent, check ambiguities, confirm missing facts with the user, and explain results clearly.
- **Local MCP Solver (`craft-planner-agent --mcp`)**: Ground affixes against the embedded PoE2 database, fetch/cache `poe.ninja` prices, validate slot/lock/family rules, compute exact crafting probabilities & expected costs, and render the clickable Equipment State Cabin (live Web URL + offline single-file HTML).

## Mandatory Step-by-Step Procedure

### 1. Parse & Ground the Starting Item
- **If the user pasted in-game `Ctrl+C` / `Ctrl+Alt+C` item text**:
  Call `parse_item_text(raw_text)` directly. This is deterministic and near-100% accurate.
- **If the user uploaded an item screenshot**:
  1. Visually extract `base_name`, `rarity` (`normal`/`magic`/`rare`), `item_level` (leave `0` if not shown — do NOT guess!), `corrupted`, and each explicit affix line with `locked` (fractured/gold) and `is_desecrated` flags. Exclude implicit/enchant/rune lines unless uncertain.
  2. Call `resolve_visual_item(...)` to map every affix against the local archived PoE2 database, infer tiers, and compute `inferred_min_ilvl`.

### 2. Hard Disambiguation & Confirmation Gate (Never Guess)
Inspect `disambiguation_hints` and `needs_confirm` from Step 1:
- **`MISSING_ITEM_LEVEL`**: Normal non-Alt screenshots do not display exact `ilvl`. Tell the user the inferred minimum `ilvl` and ask for the exact `ilvl` before solving.
- **`AMBIGUOUS_AFFIX` / `AMBIGUOUS_TIER` / `UNMATCHED_AFFIX`**: Hybrid affixes (e.g., Spell Damage + Hybrid Spell Damage/Mana) merge on non-Alt tooltips. Show the candidate list and ask the user to confirm (or suggest pressing `Ctrl+C` in-game and pasting the text).
- **Locked / Desecrated / Corrupted check**: Briefly echo the recognized starting mods + lock status if screenshot quality is low.

### 3. Sync `poe.ninja` Prices (with 4 Guardrails)
Call `refresh_prices(league, ttl_minutes=30)` before solving:
1. Always confirm the active `league` matches the user's league (Standard vs current league, SC vs HC).
2. **Missing prices are NEVER treated as 0**: report `missing_prices` explicitly.
3. If the user knows a live official trade price for an expensive Omen/Essence/Rune, call `override_price(material_key, price_ex)`.
4. If the user enables `allow_restart=true`, ask for an estimated base replacement cost (`restart_cost_ex`), since `poe.ninja` does not price rare/fractured bases.

### 4. Ground Target Rules & Validate
- **Never invent `mod_id` values.** Always call `search_mods(base_class_id, side, query, item_level)` to look up exact `mod_id`s.
- Build `target` using:
  - `any_of_slots`: single slot (1 mandatory mod, or 1-of-K OR choices occupying 1 slot).
  - `at_least_n_groups`: same-side at-least-N rule (occupies `N` slots on prefix or suffix).
- Call `validate_plan(start, target)` before solving. Note that locked/keep mods on `start` automatically reserve slots via `synced_start_locks`.

### 5. Solve, Optimality Decision Gate & Present Clickable State Cabin
Call `solve_plan(title, start, target, max_exact_states=48000, enable_desecrate=true, allow_restart=false)`.
The tool returns a **token-safe compact summary** (never dumping 1,000+ branches into context).

- **Mandatory Optimality Decision Gate**:
  If `needs_optimality_decision == true` (meaning the solver reached `max_exact_states_used` without proving global optimality):
  1. Report the current status clearly (whether a closed feasible plan was found, its expected cost, lower bound / optimality gap, and truncated transfer count).
  2. **Explicitly ask the user to choose**:
     - **Option A**: Directly output and use the current closed feasible plan (plus its clickable State Cabin links); OR
     - **Option B**: Continue raising `max_exact_states` (e.g. to `next_suggested_budget`, such as `96000`) to try proving global optimality.
  3. Only proceed with Option B if the user confirms.

When presenting a final plan, always include:
1. **Three-Tier Conclusion**:
   - **Feasibility Closure**: whether all non-zero outcomes of the selected policy are closed (`cost_trustworthy`). Never present an unclosed/truncated policy as actionable.
   - **Global Optimality**: whether `optimal_proven` is true; if false, report `lower_bound_ex`, `optimality_gap_ex`, and `optimality_gap_pct`.
   - **Model & Price Context**: `exact` vs `approx_reason`, `price_league`, `price_updated_at`, and any `missing_prices`.
2. **Mainline Summary**: expected total cost (Div / Ex), expected steps, and mainline steps.
3. **Interactive Equipment State Cabin Links**:
   - **Live Local Web State Cabin (`web_cabin_url`)**: click any step/branch to jump, expand merged outcomes, or click **「以此结果设为新起点重算」** to trigger live rolling re-solve.
   - **Offline Standalone HTML (`offline_html_path`)**: double-click anytime offline or share as a guide.
4. **On-Demand Drill-Down**:
   - If the user asks about a specific branch, call `get_step(session_id, step_key)`.
   - If the user hits a branch in-game and wants to re-solve from that state, call `re_solve_from_branch(session_id, step_key, outcome_idx)`.
