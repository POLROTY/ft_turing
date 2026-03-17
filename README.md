# ft_turing

A beginner-friendly OCaml implementation of the `ft_turing` project.

## What is already here

- A small JSON parser written with the standard library only
- Machine validation with readable error messages
- A tape simulator that prints every executed transition
- A simple `Makefile`

## Project layout

- `src/json.ml`: parses the machine description file
- `src/types.ml`: shared types
- `src/machine.ml`: validation, tape logic, and simulation
- `src/main.ml`: command-line entrypoint
- `res/`: sample machine descriptions

## Build

```sh
make
```

If `ocamlc` or `ocamlopt` are missing, install OCaml first. This repository currently uses only the OCaml standard library, so there are no extra package dependencies.

## Run

```sh
./ft_turing res/unary_add.json "111+11="
./ft_turing res/even_zeros.json "0000"
```

## Beginner roadmap

1. Read `src/types.ml` first.
2. Then read `src/machine.ml` from top to bottom.
3. Ignore `src/json.ml` until the simulator makes sense.
4. Once the simulator is clear, start designing more machine descriptions in `res/`.

## Scope

This repository is focused on the mandatory simulator work only.
