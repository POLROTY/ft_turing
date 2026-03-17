# machine.ml

The core of the simulator. This module:

1. Converts raw `Json.value` trees into validated `Types.machine` records.
2. Simulates the machine step-by-step on an input string.
3. Renders the tape and transitions to stdout.

---

## Error handling

```ocaml
exception Machine_error of string
let fail message = raise (Machine_error message)
```

All validation failures and runtime errors are funnelled through `fail`. `main.ml` catches `Machine_error` and prints the message before exiting with code 1.

---

## JSON → machine (loading and validation)

### Helper extractors

These small functions convert a `Json.value` into a specific OCaml type, calling `fail` if the shape is wrong:

| Function | Input | Output |
|---|---|---|
| `object_field key fields` | association list | the value for `key`; fails if missing |
| `string_of_json` | `Json.value` | `string`; fails if not `JString` |
| `list_of_json` | `Json.value` | `value list`; fails if not `JArray` |
| `object_of_json` | `Json.value` | `(string * value) list`; fails if not `JObject` |
| `char_of_string field_name s` | `string` | `char`; fails if `String.length s <> 1` |

### Uniqueness checks

```ocaml
unique_strings name values   (* checks for duplicate state names *)
unique_chars   name values   (* checks for duplicate alphabet symbols *)
```

Both use a hashtable to detect duplicates in a single pass.

### `parse_action`

Maps the strings `"LEFT"` and `"RIGHT"` to the `Types.action` variant. Any other string is a validation error.

### `parse_transition state alphabet states json_value`

Parses one transition object from JSON and validates:
- `read` symbol is in the alphabet.
- `write` symbol is in the alphabet.
- `to_state` is a known state.

### `parse_transitions alphabet states finals json_value`

Parses the entire `"transitions"` object. For each state it:
1. Confirms the state exists in `states`.
2. Parses all its transition entries.
3. Ensures no two transitions in the same state read the same symbol (determinism).
4. Verifies every non-final state has at least one transition defined.

Returns a `(string, transition list) Hashtbl.t`.

### `of_json`

Top-level JSON-to-machine converter. Extracts all fields, runs all cross-field validations:

- `blank` must be in `alphabet`.
- `initial` must be in `states`.
- Every state in `finals` must be in `states`.
- Delegates transition parsing to `parse_transitions`.

### `load path`

```ocaml
val load : string -> Types.machine
```

Reads and parses the JSON file at `path`, then calls `of_json`. Wraps `Sys_error` (file not found, etc.) and `Json.Parse_error` into `Machine_error` so the caller only needs to handle one exception type.

---

## Input validation

```ocaml
val validate_input : Types.machine -> string -> unit
```

Iterates over every character in the input string:
- Fails if a character equals `blank` (blank cells are implicit, not written in the input).
- Fails if a character is not in the alphabet.

---

## Tape operations

### `initial_tape machine input`

Constructs the starting tape from the input string:
- Empty input → tape consists of a single blank cell.
- Non-empty input → head is on the first character; the rest of the characters fill `right`.

### `write_and_move blank tape transition`

Applies one transition to the tape and returns the new tape:

**Move RIGHT:**
- Push `transition.write` onto `left_rev`.
- Pop the first element of `right` as the new `head` (or use `blank` if `right` is empty).

**Move LEFT:**
- Push `transition.write` onto the front of `right`.
- Pop the first element of `left_rev` as the new `head` (or use `blank` if `left_rev` is empty).

The tape is never mutated; a new record is returned each step.

---

## Display

### `render_tape machine tape`

Produces a printable snapshot of the tape. The head cell is wrapped in `<` and `>`. Example:

```
[..<1>11+11=............]
```

The rendering logic:
1. Reconstructs the full cell list (`List.rev left_rev @ [head] @ right`).
2. Finds the last non-blank cell to determine how much of the tape to show.
3. Adds 12 cells of padding beyond the last used cell.
4. Pads shorter tapes with blank symbols.

### `transition_to_string from_state transition`

Formats a transition as:

```
(state, symbol) -> (to_state, write_symbol, DIRECTION)
```

### `print_header machine`

Prints the machine's name, alphabet, states, initial state, finals, and all transitions before the simulation begins. Separated from the simulation output by lines of `*` characters.

---

## Simulation

### `is_final machine state`

Returns `true` if `state` is in `machine.finals`.

### `transition_for machine state symbol`

Looks up `state` in the transitions hashtable, then finds the transition whose `read` field matches `symbol`. Returns `None` if no matching transition exists (machine would block).

### `run machine input`

```ocaml
val run : Types.machine -> string -> (int, string) result
```

1. Validates the input.
2. Prints the header.
3. Runs the recursive simulation loop starting from `machine.initial` and `initial_tape machine input`.

Each loop iteration:
- If the current state is final → return `Ok steps`.
- Look up the applicable transition. If none → return `Error` (machine blocked).
- Print the current tape and the transition being fired.
- Apply `write_and_move` to get the next tape.
- Recurse with the new state, new tape, and `steps + 1`.

The step counter is passed as an accumulator so the total is available at the end.
