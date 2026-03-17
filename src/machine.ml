open Types

exception Machine_error of string

let fail message = raise (Machine_error message)

let object_field key fields =
  match List.assoc_opt key fields with
  | Some value -> value
  | None -> fail (Printf.sprintf "missing JSON field \"%s\"" key)

let string_of_json = function
  | Json.JString value -> value
  | _ -> fail "expected a JSON string"

let list_of_json = function
  | Json.JArray values -> values
  | _ -> fail "expected a JSON array"

let object_of_json = function
  | Json.JObject fields -> fields
  | _ -> fail "expected a JSON object"

let char_of_string field_name value =
  if String.length value <> 1 then
    fail (Printf.sprintf "field \"%s\" must contain strings of length 1" field_name)
  else
    value.[0]

let unique_strings name values =
  let seen = Hashtbl.create 32 in
  List.iter
    (fun value ->
      if Hashtbl.mem seen value then
        fail (Printf.sprintf "duplicate value \"%s\" in %s" value name)
      else
        Hashtbl.add seen value ())
    values

let unique_chars name values =
  let seen = Hashtbl.create 32 in
  List.iter
    (fun value ->
      if Hashtbl.mem seen value then
        fail (Printf.sprintf "duplicate symbol '%c' in %s" value name)
      else
        Hashtbl.add seen value ())
    values

let parse_action = function
  | "LEFT" -> Left
  | "RIGHT" -> Right
  | value -> fail (Printf.sprintf "unknown action \"%s\"" value)

let parse_transition state alphabet states json_value =
  let fields = object_of_json json_value in
  let read = char_of_string "read" (string_of_json (object_field "read" fields)) in
  let to_state = string_of_json (object_field "to_state" fields) in
  let write = char_of_string "write" (string_of_json (object_field "write" fields)) in
  let action = parse_action (string_of_json (object_field "action" fields)) in
  if not (List.mem read alphabet) then
    fail (Printf.sprintf "state \"%s\" reads unknown symbol '%c'" state read);
  if not (List.mem write alphabet) then
    fail (Printf.sprintf "state \"%s\" writes unknown symbol '%c'" state write);
  if not (List.mem to_state states) then
    fail (Printf.sprintf "transition from \"%s\" points to unknown state \"%s\"" state to_state);
  { read; to_state; write; action }

let parse_transitions alphabet states finals json_value =
  let fields = object_of_json json_value in
  let table = Hashtbl.create 32 in
  List.iter
    (fun (state, transitions_json) ->
      if not (List.mem state states) then
        fail (Printf.sprintf "transitions defined for unknown state \"%s\"" state);
      let transitions =
        list_of_json transitions_json
        |> List.map (parse_transition state alphabet states)
      in
      let seen = Hashtbl.create 16 in
      List.iter
        (fun transition ->
          if Hashtbl.mem seen transition.read then
            fail
              (Printf.sprintf
                 "state \"%s\" has more than one transition for '%c'"
                 state
                 transition.read)
          else
            Hashtbl.add seen transition.read ())
        transitions;
      Hashtbl.add table state transitions)
    fields;
  List.iter
    (fun state ->
      if (not (List.mem state finals)) && not (Hashtbl.mem table state) then
        fail (Printf.sprintf "non-final state \"%s\" has no transitions" state))
    states;
  table

let of_json = function
  | Json.JObject fields ->
      let name = string_of_json (object_field "name" fields) in
      let alphabet =
        list_of_json (object_field "alphabet" fields)
        |> List.map string_of_json
        |> List.map (char_of_string "alphabet")
      in
      let blank = char_of_string "blank" (string_of_json (object_field "blank" fields)) in
      let states = list_of_json (object_field "states" fields) |> List.map string_of_json in
      let initial = string_of_json (object_field "initial" fields) in
      let finals = list_of_json (object_field "finals" fields) |> List.map string_of_json in
      unique_chars "alphabet" alphabet;
      unique_strings "states" states;
      unique_strings "finals" finals;
      if not (List.mem blank alphabet) then
        fail "blank symbol must be part of the alphabet";
      if not (List.mem initial states) then
        fail "initial state must belong to the states list";
      List.iter
        (fun state ->
          if not (List.mem state states) then
            fail (Printf.sprintf "final state \"%s\" is missing from states" state))
        finals;
      let transitions =
        parse_transitions alphabet states finals (object_field "transitions" fields)
      in
      { name; alphabet; blank; states; initial; finals; transitions }
  | _ -> fail "top-level JSON must be an object"

let load path =
  try Json.from_file path |> of_json with
  | Sys_error message -> fail message
  | Json.Parse_error message -> fail message

let validate_input machine input =
  String.iter
    (fun symbol ->
      if symbol = machine.blank then
        fail "input must not contain the blank symbol"
      else if not (List.mem symbol machine.alphabet) then
        fail (Printf.sprintf "input contains symbol '%c' outside the machine alphabet" symbol))
    input

let initial_tape machine input =
  if input = "" then
    { left_rev = []; head = machine.blank; right = [] }
  else
    {
      left_rev = [];
      head = input.[0];
      right = List.init (String.length input - 1) (fun index -> input.[index + 1]);
    }

let is_final machine state = List.mem state machine.finals

let transition_for machine state symbol =
  match Hashtbl.find_opt machine.transitions state with
  | None -> None
  | Some transitions -> List.find_opt (fun transition -> transition.read = symbol) transitions

let write_and_move blank tape transition =
  match transition.action with
  | Right ->
      let new_left = transition.write :: tape.left_rev in
      begin
        match tape.right with
        | next :: rest -> { left_rev = new_left; head = next; right = rest }
        | [] -> { left_rev = new_left; head = blank; right = [] }
      end
  | Left ->
      let new_right = transition.write :: tape.right in
      begin
        match tape.left_rev with
        | next :: rest -> { left_rev = rest; head = next; right = new_right }
        | [] -> { left_rev = []; head = blank; right = new_right }
      end

let string_of_action = function
  | Left -> "LEFT"
  | Right -> "RIGHT"

let transition_to_string from_state transition =
  Printf.sprintf
    "(%s, %c) -> (%s, %c, %s)"
    from_state
    transition.read
    transition.to_state
    transition.write
    (string_of_action transition.action)

let string_of_char_list values =
  values |> List.map (String.make 1) |> String.concat ", "

let string_of_string_list values = String.concat ", " values

let print_header machine =
  let stars = String.make 80 '*' in
  print_endline stars;
  Printf.printf "%s\n" machine.name;
  print_endline stars;
  Printf.printf "Alphabet: [ %s ]\n" (string_of_char_list machine.alphabet);
  Printf.printf "States : [ %s ]\n" (string_of_string_list machine.states);
  Printf.printf "Initial : %s\n" machine.initial;
  Printf.printf "Finals : [ %s ]\n" (string_of_string_list machine.finals);
  List.iter
    (fun state ->
      match Hashtbl.find_opt machine.transitions state with
      | None -> ()
      | Some transitions ->
          List.iter (fun transition -> print_endline (transition_to_string state transition)) transitions)
    machine.states;
  print_endline stars

let render_tape machine tape =
  let left = List.rev tape.left_rev in
  let cells = left @ (tape.head :: tape.right) in
  let head_index = List.length left in
  let rec last_non_blank index last = function
    | [] -> last
    | value :: rest ->
        let last' = if value = machine.blank then last else index in
        last_non_blank (index + 1) last' rest
  in
  let last_used = max head_index (last_non_blank 0 0 cells) in
  let total = max (last_used + 1) (head_index + 1) + 12 in
  let rec take_with_padding remaining values =
    if remaining = 0 then
      []
    else
      match values with
      | [] -> machine.blank :: take_with_padding (remaining - 1) []
      | value :: rest -> value :: take_with_padding (remaining - 1) rest
  in
  let rendered = take_with_padding total cells in
  let buffer = Buffer.create (total + 4) in
  Buffer.add_char buffer '[';
  List.iteri
    (fun index symbol ->
      if index = head_index then Buffer.add_char buffer '<';
      Buffer.add_char buffer symbol;
      if index = head_index then Buffer.add_char buffer '>')
    rendered;
  Buffer.add_char buffer ']';
  Buffer.contents buffer

let run machine input =
  validate_input machine input;
  print_header machine;
  let rec loop state tape steps =
    if is_final machine state then
      Ok steps
    else
      match transition_for machine state tape.head with
      | None ->
          Error
            (Printf.sprintf "machine blocked in state \"%s\" while reading '%c'" state tape.head)
      | Some transition ->
          Printf.printf
            "%s %s\n"
            (render_tape machine tape)
            (transition_to_string state transition);
          let next_tape = write_and_move machine.blank tape transition in
          loop transition.to_state next_tape (steps + 1)
  in
  loop machine.initial (initial_tape machine input) 0
