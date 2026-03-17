# types.ml

Defines all shared data structures used throughout the project. Every other module depends on this file.

## Types

### `action`

```ocaml
type action = Left | Right
```

Direction the tape head moves after a transition fires.

---

### `transition`

```ocaml
type transition = {
  read     : char;
  to_state : string;
  write    : char;
  action   : action;
}
```

One row in the machine's transition table. When the head reads `read` in the current state, it writes `write`, moves in the `action` direction, and the machine enters `to_state`.

---

### `machine`

```ocaml
type machine = {
  name        : string;
  alphabet    : char list;
  blank       : char;
  states      : string list;
  initial     : string;
  finals      : string list;
  transitions : (string, transition list) Hashtbl.t;
}
```

The fully validated machine description loaded from a JSON file.

| Field         | Meaning                                                  |
|---------------|----------------------------------------------------------|
| `name`        | Human-readable label printed in the header               |
| `alphabet`    | Every symbol the machine is allowed to read or write     |
| `blank`       | The "empty cell" symbol; must be in `alphabet`           |
| `states`      | Complete list of state names                             |
| `initial`     | State the machine starts in                              |
| `finals`      | Halting states — reaching one ends the simulation        |
| `transitions` | Map from state name → list of transitions for that state |

The `transitions` hashtable stores lists rather than a per-symbol hashtable so the order defined in the JSON is preserved for display purposes.

---

### `tape`

```ocaml
type tape = {
  left_rev : char list;
  head     : char;
  right    : char list;
}
```

A purely functional representation of an infinite tape. The tape is split at the head position:

- `left_rev` — all cells to the **left** of the head, stored in **reverse order** (the nearest cell is at the front of the list) so that moving left is O(1).
- `head` — the symbol currently under the read/write head.
- `right` — cells to the **right** of the head in normal left-to-right order.

Cells beyond the stored range are implicitly `blank`.

---

### `configuration`

```ocaml
type configuration = {
  state : string;
  tape  : tape;
}
```

A snapshot of the machine at one point in time: the current state and the current tape. This type is defined here but is not used directly by the simulation loop (which passes state and tape as separate arguments).
