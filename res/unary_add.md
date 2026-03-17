# unary_add.json

A Turing machine that adds two unary numbers.

## Input format

```
{ones}+{ones}=
```

Example: `111+11=` represents 3 + 2.

## Alphabet

| Symbol | Meaning |
|---|---|
| `1` | A tally mark (one unit) |
| `+` | Addition operator / working marker |
| `=` | End-of-expression marker |
| `.` | Blank cell |

## How it works

The machine moves ones from the right side of `+` to the left side, one at a time, by repurposing the `+` symbol as a "hole" marker. Once all ones have been moved, the `+` and `=` are erased.

### Step-by-step

1. **`seek_plus`** — scan right over `1`s until `+` is found. Stay in this state; do not modify anything.

2. **`inspect_after_hole`** — look at the cell immediately right of `+`:
   - If `1`: there is still a one to move. Go to `fill_old_hole`.
   - If `=`: the right side is exhausted. Go to `erase_hole`.

3. **`fill_old_hole`** — the head is on the `1` just right of `+`, the `+` behind us is a hole. Write `+` over the `1` (pushing the hole one cell right) and move left to the old `+`.

4. **`move_to_new_hole`** — now sitting on the old `+` position, which should be written as `1` to fill it. Write `1` and move right to the new `+` hole.

5. **`erase_hole`** — the right side is empty. Erase `+` (write `.`) and move left. This leaves us at the last `1` of the now-combined left side with `=` and `+` both gone.

6. **`HALT`** — terminal state.

### Net result

`111+11=` → `11111..` (the five `1`s are contiguous on the left; the `+` and `=` become blanks).

## States

| State | Role |
|---|---|
| `seek_plus` | Scan right to find `+` |
| `inspect_after_hole` | Decide whether to move another `1` or finish |
| `fill_old_hole` | Mark the `1` as the new `+` (hole) |
| `move_to_new_hole` | Fill the old hole with `1`, advance to new hole |
| `erase_hole` | Clean up: erase `+` and `=` |
| `HALT` | Final halting state |

## Example trace (3 + 2)

```
Input:  111+11=
Output: 11111..
```

Each iteration of the loop moves one `1` from right of `+` to left, effectively shifting the `+` rightward until it meets `=`.
