# even_zeros.json

A Turing machine that decides whether the number of `0`s in the input is even.

## Input format

A string of `0` characters, e.g. `0000`. The input must contain only `0`s.

## Alphabet

| Symbol | Meaning |
|---|---|
| `0` | Input character |
| `y` | Yes (output written to tape) |
| `n` | No (output written to tape) |
| `.` | Blank cell |

## How it works

The machine uses two states as a parity toggle:

- **`even`** — the number of `0`s seen so far is even (this is also the start state, encoding "zero zeros seen → even").
- **`odd`** — the number of `0`s seen so far is odd.

Each `0` flips the state. When a blank (end of input) is encountered, the current state determines the result.

### Decision logic

| End state reached at blank | Written output |
|---|---|
| `even` | `y` (even count) |
| `odd` | `n` (odd count) |

### Handling unexpected symbols

If the head reads `y` or `n` while in `even` or `odd`, the machine transitions to `write_no`. This guards against invalid inputs that already contain output symbols.

## States

| State | Role |
|---|---|
| `even` | Parity is even; scan right |
| `odd` | Parity is odd; scan right |
| `write_yes` | Blank reached with even parity; write `y` |
| `write_no` | Blank reached with odd parity (or bad input); write `n` |
| `HALT` | Final halting state |

## Examples

| Input | Output symbol | Reason |
|---|---|---|
| `` (empty) | `y` | 0 zeros is even |
| `0` | `n` | 1 zero is odd |
| `00` | `y` | 2 zeros is even |
| `0000` | `y` | 4 zeros is even |
| `000` | `n` | 3 zeros is odd |
