let usage () =
  print_endline "usage: ft_turing [-h] jsonfile input";
  print_endline "positional arguments:";
  print_endline "  jsonfile    json description of the machine";
  print_endline "  input       input of the machine";
  print_endline "optional arguments:";
  print_endline "  -h, --help  show this help message and exit"

let () =
  let args = Array.to_list Sys.argv |> List.tl in
  match args with
  | [ "-h" ] | [ "--help" ] ->
      usage ();
      exit 0
  | [ json_path; input ] ->
      begin
        try
          let machine = Machine.load json_path in
          match Machine.run machine input with
          | Ok steps ->
              Printf.printf "Machine halted successfully after %d step(s).\n" steps;
              exit 0
          | Error message ->
              prerr_endline ("Error: " ^ message);
              exit 1
        with
        | Machine.Machine_error message ->
            prerr_endline ("Error: " ^ message);
            exit 1
      end
  | _ ->
      usage ();
      exit 1
