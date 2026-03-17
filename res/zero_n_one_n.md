# zero_n_one_n.json

A Turing machine that decides whether the input matches the language **0ⁿ1ⁿ** — exactly n zeros followed by exactly n ones, for some n ≥ 0.

## Input format

A string like `0011`, `000111`, or `01`. The input must consist only of `0`s followed by `1`s (no mixing).

## Alphabet

| Symbol | Meaning |
|---|---|
| `0` | Input zero |
| `1` | Input one |
| `X` | Consumed `0` (matched) |
| `Y` | Consumed `1` (matched) |
| `y` | Yes output |
| `n` | No output |
| `.` | Blank cell |

## How it works

The machine pairs each `0` with one `1` by replacing them with `X` and `Y` respectively. If every `0` can be matched with exactly one `1` and nothing is left over, the input is in the language.

### Algorithm

1. **`scan_start`** — find the leftmost unconsumed `0`:
   - Skip `X` (already matched zeros).
   - Read `0` → replace with `X`, go to `find_one`.
   - Read `Y` → all zeros used; check that no `1`s remain → `check_done`.
   - Read `1` → a `1` appears before all `0`s are matched → `write_no`.
   - Read `.` → input is empty (0 zeros, 0 ones; valid) → `write_yes`.

2. **`find_one`** — scan right to find the first unconsumed `1`:
   - Skip `0`, `X`, `Y` moving right.
   - Read `1` → match found; replace with `Y`, move left, go to `return_left`.
   - Read `.` → ran out of `1`s before `0`s; more `0`s than `1`s → `write_no`.

3. **`return_left`** — scan left back to the blank at the left boundary (`.`), then move right to restart `scan_start`.

4. **`check_done`** — verify no `1`s remain after all `0`s are matched:
   - Skip `Y` moving right.
   - Read `.` → nothing left → `write_yes`.
   - Read `0` or `1` → leftover characters → `write_no`.

5. **`write_yes` / `write_no`** — write `y` or `n` to the tape and halt.

## States

| State | Role |
|---|---|
| `scan_start` | Find the next `0` to match |
| `find_one` | Scan right to find a `1` to pair with |
| `return_left` | Return to the left boundary |
| `check_done` | Confirm no unmatched `1`s remain |
| `write_yes` | Write `y` and halt |
| `write_no` | Write `n` and halt |
| `HALT` | Final halting state |

## Examples

| Input | Output | Reason |
|---|---|---|
| `` (empty) | `y` | 0 zeros, 0 ones: valid |
| `01` | `y` | 1 zero, 1 one |
| `0011` | `y` | 2 zeros, 2 ones |
| `000111` | `y` | 3 zeros, 3 ones |
| `001` | `n` | 2 zeros, 1 one |
| `0111` | `n` | 1 zero, 3 ones |
| `10` | `n` | Ones before zeros |
| `0110` | `n` | Mixed order |
