# json.ml

A hand-written recursive-descent JSON parser that uses only the OCaml standard library. No external packages are required.

## Why a custom parser?

The project has no package manager setup, so rather than pulling in a dependency, the JSON grammar is implemented directly. The parser is a straightforward translation of the JSON spec into mutually recursive functions.

---

## Value type

```ocaml
type value =
  | JObject of (string * value) list
  | JArray  of value list
  | JString of string
  | JBool   of bool
  | JNull
  | JNumber of string
```

Numbers are kept as raw strings because the machine description only needs them if you were to extend the format. Nothing in the current codebase converts `JNumber` to a numeric type.

---

## Parser state

```ocaml
type parser = {
  text : string;
  mutable pos : int;
}
```

A mutable position index into an immutable string. All parser functions take this record and advance `pos` as they consume characters.

### Low-level helpers

| Function | Purpose |
|---|---|
| `peek` | Returns `Some c` at the current position without advancing, or `None` at end-of-input |
| `consume` | Returns the current character and advances `pos` by one; raises `Parse_error` at end-of-input |
| `skip_spaces` | Recursively skips whitespace (`' '`, `'\n'`, `'\r'`, `'\t'`) |
| `expect_char` | Consumes one character and raises `Parse_error` if it doesn't match the expected value |
| `expect_keyword` | Consumes a full keyword string character-by-character (used for `true`, `false`, `null`) |

---

## Parsing functions

### `parse_string`

Handles the full JSON string grammar including all escape sequences:

| Escape | Result |
|---|---|
| `\"` | `"` |
| `\\` | `\` |
| `\/` | `/` |
| `\b` | backspace |
| `\f` | form feed |
| `\n` | newline |
| `\r` | carriage return |
| `\t` | tab |
| `\uXXXX` | ASCII character (only code points ≤ 255 are supported) |

Uses a `Buffer` for efficient character-by-character accumulation.

### `parse_number`

Greedily consumes characters that look like part of a number (`0-9`, `-`, `+`, `.`, `e`, `E`). No numeric validation is performed; the raw string is stored in `JNumber`.

### `parse_value` (recursive)

Dispatches to the correct sub-parser based on the next character:

| Character | Parser called |
|---|---|
| `{` | `parse_object` |
| `[` | `parse_array` |
| `"` | `parse_string` → `JString` |
| `t` | `expect_keyword "true"` → `JBool true` |
| `f` | `expect_keyword "false"` → `JBool false` |
| `n` | `expect_keyword "null"` → `JNull` |
| `0-9` or `-` | `parse_number` → `JNumber` |

### `parse_array`

Reads `[`, then alternates between parsing a value and expecting either `,` (continue) or `]` (stop). Returns `JArray` with elements in their original order.

### `parse_object`

Reads `{`, then alternates between parsing a `"key": value` pair and expecting `,` or `}`. Returns `JObject` as an association list, preserving insertion order.

---

## Public API

```ocaml
val parse     : string -> value
val from_file : string -> value
```

- `parse text` — parses a JSON document from a string. Raises `Parse_error` if the text is invalid or has trailing characters.
- `from_file path` — reads the file at `path` into a string, then calls `parse`. Uses `Fun.protect` to guarantee the channel is closed even if parsing raises an exception.

---

## Error handling

All errors are reported through:

```ocaml
exception Parse_error of string
```

The message includes the byte offset where the error was detected, making it easy to locate malformed input.
