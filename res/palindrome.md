# palindrome.json

A Turing machine that decides whether a binary string is a palindrome (reads the same forwards and backwards).

## Input format

A string of `0`s and `1`s, e.g. `10101` or `1001`.

## Alphabet

| Symbol | Meaning |
|---|---|
| `0` | Input bit |
| `1` | Input bit |
| `X` | Used `0` (consumed from left or matched on right) |
| `Y` | Used `1` (consumed from left or matched on right) |
| `y` | Yes output |
| `n` | No output |
| `.` | Blank cell |

## How it works

The machine repeatedly peels one character off each end and checks that they match. The markers `X` and `Y` replace consumed characters so the boundaries shrink inward each round.

### Algorithm

1. **`pick_left`** — find the leftmost unconsumed character (skip over `X`/`Y`):
   - Read `0` → replace with `X`, go to `seek_right_zero`.
   - Read `1` → replace with `Y`, go to `seek_right_one`.
   - Read `.` → all characters consumed; the string is a palindrome → `write_yes`.

2. **`seek_right_zero` / `seek_right_one`** — scan right to the blank at the end of the tape, then move left one to land on the rightmost unconsumed character.

3. **`check_zero`** (expecting the right end to be `0`):
   - Skip `X`/`Y` moving left.
   - Read `0` → match; replace with `X`, move left, go to `go_home`.
   - Read `.` → only one character remained (odd-length, middle element); still a match; go to `go_home`.
   - Read `1` → mismatch → `write_no`.

4. **`check_one`** (expecting the right end to be `1`):
   - Skip `X`/`Y` moving left.
   - Read `1` → match; replace with `Y`, move left, go to `go_home`.
   - Read `.` → middle element; still a match → `go_home`.
   - Read `0` → mismatch → `write_no`.

5. **`go_home`** — scan left until `.` (left end), then move right one to restart at `pick_left`.

6. **`write_yes` / `write_no`** — `write_no` scans right to the blank, then both write their output symbol and halt.

## States

| State | Role |
|---|---|
| `pick_left` | Read and consume the leftmost character |
| `seek_right_zero` | Carry `0` to the right end |
| `seek_right_one` | Carry `1` to the right end |
| `check_zero` | Verify the rightmost character is also `0` |
| `check_one` | Verify the rightmost character is also `1` |
| `go_home` | Return to the left boundary for the next iteration |
| `write_yes` | Write `y` and halt |
| `write_no` | Write `n` and halt |
| `HALT` | Final halting state |

## Examples

| Input | Output | Reason |
|---|---|---|
| `101` | `y` | Reads the same forwards and backwards |
| `1001` | `y` | Palindrome |
| `10` | `n` | `1` ≠ `0` |
| `0` | `y` | Single character is always a palindrome |
| `` (empty) | `y` | Empty string is a palindrome |
