type value =
  | JObject of (string * value) list
  | JArray of value list
  | JString of string
  | JBool of bool
  | JNull
  | JNumber of string

exception Parse_error of string

type parser = {
  text : string;
  mutable pos : int;
}

let error parser message =
  raise (Parse_error (Printf.sprintf "JSON error at position %d: %s" parser.pos message))

let peek parser =
  if parser.pos >= String.length parser.text then
    None
  else
    Some parser.text.[parser.pos]

let consume parser =
  match peek parser with
  | None -> error parser "unexpected end of input"
  | Some c ->
      parser.pos <- parser.pos + 1;
      c

let rec skip_spaces parser =
  match peek parser with
  | Some (' ' | '\n' | '\r' | '\t') ->
      parser.pos <- parser.pos + 1;
      skip_spaces parser
  | _ -> ()

let expect_char parser expected =
  let got = consume parser in
  if got <> expected then
    error parser (Printf.sprintf "expected '%c' but found '%c'" expected got)

let expect_keyword parser keyword value =
  let rec loop index =
    if index = String.length keyword then
      value
    else
      let got = consume parser in
      if got <> keyword.[index] then
        error parser (Printf.sprintf "expected \"%s\"" keyword)
      else
        loop (index + 1)
  in
  loop 0

let parse_hex_digit c =
  match c with
  | '0' .. '9' -> Char.code c - Char.code '0'
  | 'a' .. 'f' -> 10 + Char.code c - Char.code 'a'
  | 'A' .. 'F' -> 10 + Char.code c - Char.code 'A'
  | _ -> -1

let parse_unicode_escape parser =
  let digits = Array.init 4 (fun _ -> consume parser) in
  let code =
    Array.fold_left
      (fun acc c ->
        let digit = parse_hex_digit c in
        if digit < 0 then error parser "invalid unicode escape";
        (acc * 16) + digit)
      0
      digits
  in
  if code > 255 then
    error parser "only ASCII unicode escapes are supported"
  else
    Char.chr code

let parse_string parser =
  expect_char parser '"';
  let buffer = Buffer.create 32 in
  let rec loop () =
    match consume parser with
    | '"' -> Buffer.contents buffer
    | '\\' ->
        let escaped =
          match consume parser with
          | '"' -> '"'
          | '\\' -> '\\'
          | '/' -> '/'
          | 'b' -> '\b'
          | 'f' -> '\012'
          | 'n' -> '\n'
          | 'r' -> '\r'
          | 't' -> '\t'
          | 'u' -> parse_unicode_escape parser
          | c -> error parser (Printf.sprintf "invalid escape sequence \\%c" c)
        in
        Buffer.add_char buffer escaped;
        loop ()
    | c ->
        Buffer.add_char buffer c;
        loop ()
  in
  loop ()

let parse_number parser =
  let buffer = Buffer.create 16 in
  let rec loop () =
    match peek parser with
    | Some ('0' .. '9' | '-' | '+' | '.' | 'e' | 'E') as maybe_c ->
        let c =
          match maybe_c with
          | Some value -> value
          | None -> assert false
        in
        Buffer.add_char buffer c;
        parser.pos <- parser.pos + 1;
        loop ()
    | _ -> Buffer.contents buffer
  in
  JNumber (loop ())

let rec parse_value parser =
  skip_spaces parser;
  match peek parser with
  | Some '{' -> parse_object parser
  | Some '[' -> parse_array parser
  | Some '"' -> JString (parse_string parser)
  | Some 't' -> expect_keyword parser "true" (JBool true)
  | Some 'f' -> expect_keyword parser "false" (JBool false)
  | Some 'n' -> expect_keyword parser "null" JNull
  | Some ('0' .. '9' | '-') -> parse_number parser
  | Some c -> error parser (Printf.sprintf "unexpected character '%c'" c)
  | None -> error parser "expected a JSON value"

and parse_array parser =
  expect_char parser '[';
  skip_spaces parser;
  let rec loop values =
    skip_spaces parser;
    match peek parser with
    | Some ']' ->
        parser.pos <- parser.pos + 1;
        JArray (List.rev values)
    | _ ->
        let value = parse_value parser in
        skip_spaces parser;
        begin
          match peek parser with
          | Some ',' ->
              parser.pos <- parser.pos + 1;
              loop (value :: values)
          | Some ']' ->
              parser.pos <- parser.pos + 1;
              JArray (List.rev (value :: values))
          | _ -> error parser "expected ',' or ']' in array"
        end
  in
  loop []

and parse_object parser =
  expect_char parser '{';
  skip_spaces parser;
  let rec loop members =
    skip_spaces parser;
    match peek parser with
    | Some '}' ->
        parser.pos <- parser.pos + 1;
        JObject (List.rev members)
    | Some '"' ->
        let key = parse_string parser in
        skip_spaces parser;
        expect_char parser ':';
        let value = parse_value parser in
        skip_spaces parser;
        begin
          match peek parser with
          | Some ',' ->
              parser.pos <- parser.pos + 1;
              loop ((key, value) :: members)
          | Some '}' ->
              parser.pos <- parser.pos + 1;
              JObject (List.rev ((key, value) :: members))
          | _ -> error parser "expected ',' or '}' in object"
        end
    | _ -> error parser "expected a string key or '}'"
  in
  loop []

let parse text =
  let parser = { text; pos = 0 } in
  let value = parse_value parser in
  skip_spaces parser;
  if parser.pos <> String.length parser.text then
    error parser "trailing characters after JSON document";
  value

let read_file path =
  let channel = open_in path in
  Fun.protect
    (fun () ->
      let length = in_channel_length channel in
      really_input_string channel length)
    ~finally:(fun () -> close_in channel)

let from_file path = parse (read_file path)
