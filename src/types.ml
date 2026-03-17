type action =
  | Left
  | Right

type transition = {
  read : char;
  to_state : string;
  write : char;
  action : action;
}

type machine = {
  name : string;
  alphabet : char list;
  blank : char;
  states : string list;
  initial : string;
  finals : string list;
  transitions : (string, transition list) Hashtbl.t;
}

type tape = {
  left_rev : char list;
  head : char;
  right : char list;
}

type configuration = {
  state : string;
  tape : tape;
}
