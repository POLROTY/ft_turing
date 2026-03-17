# ft_turing

An OCaml implementation of the `ft_turing` project. minus machine number 5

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
