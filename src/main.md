# main.ml

The command-line entry point. Parses arguments, delegates to `Machine`, and maps the result to an exit code.

---

## Usage

```
ft_turing [-h] jsonfile input
```

| Argument | Description |
|---|---|
| `jsonfile` | Path to a JSON file describing the Turing machine |
| `input` | The string the machine will run on |
| `-h` / `--help` | Print usage and exit 0 |

---

## Argument handling

`Sys.argv` is converted to a list and the program name (index 0) is dropped with `List.tl`. Pattern matching selects the behaviour:

| Pattern | Action |
|---|---|
| `["-h"]` or `["--help"]` | Print usage, exit 0 |
| `[json_path; input]` | Run the machine (see below) |
| Anything else | Print usage, exit 1 |

---

## Run flow

1. Call `Machine.load json_path` — reads the JSON file and produces a validated `Types.machine`. Raises `Machine_error` on any problem (file not found, bad JSON, validation failure).
2. Call `Machine.run machine input` — simulates the machine and returns `Ok steps` on halt or `Error message` if the machine blocks.
3. On `Ok steps` — print the step count and exit 0.
4. On `Error message` — print the error to stderr and exit 1.
5. Any uncaught `Machine.Machine_error` (e.g. from `load`) is caught by the outer `try`/`with`, printed to stderr, and exits 1.

---

## Exit codes

| Code | Meaning |
|---|---|
| 0 | Machine halted successfully, or help was requested |
| 1 | Any error (bad arguments, invalid JSON, blocked machine, etc.) |
