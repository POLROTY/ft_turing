# unary_sub.json

A Turing machine that subtracts two unary numbers.

## Input format

```
{ones}-{ones}=
```

Example: `111-1=` represents 3 − 1. The result must be ≥ 0 (no negative numbers).

## Alphabet

| Symbol | Meaning |
|---|---|
| `1` | A tally mark (one unit) |
| `-` | Subtraction operator |
| `=` | End-of-expression marker |
| `.` | Blank cell |

## How it works

The machine pairs one `1` from the right operand with one `1` from the left operand, erasing both. It repeats until the right side is empty, leaving the difference on the left.

### Step-by-step

1. **`scanright`** — move right over everything until `=` is found. Erase `=` (write `.`) and move left.

2. **`eraseone`** — now just left of where `=` was. Look at the symbol:
   - If `1`: this is the rightmost `1` of the right operand. Erase it (write `=` as a new end-marker) and move left to find the matching `1` on the left.
   - If `-`: the right side is empty (subtraction is complete). Erase `-` (write `.`) and halt.

3. **`subone`** — scan left over `1`s to find `-`.

4. **`skip`** — just crossed `-`, now looking for the rightmost remaining `1` of the left operand:
   - Scan left over blanks.
   - When a `1` is found, erase it (write `.`) and move right to restart from `scanright`.

5. **`HALT`** — terminal state.

### Net result

`111-1=` → `.11...` — the two `1`s for the answer remain; the subtracted one and the operators become blanks.

## States

| State | Role |
|---|---|
| `scanright` | Scan right to the `=` end marker |
| `eraseone` | Erase the rightmost `1` of the right operand (or halt if done) |
| `subone` | Scan left to `-` |
| `skip` | Scan left past `-` to erase one `1` from the left operand |
| `HALT` | Final halting state |

## Notes

- If the right operand is larger than the left, the machine will erase all left-side `1`s. The tape will show only blanks as the result (represents 0, but the machine does not produce an explicit `0` symbol).
- The `=` symbol is reused as a scan boundary during execution; it marks "one step left of where we need to erase next."
