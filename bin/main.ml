(* derivative <project root> (<requests.jsonl> | --from-manuscript <manuscript.jsonl>) --out DIR [--work DIR]
   Lowers the regions asked to C ABI functions into DIR, a project of its own for Xipe Totec (llvm_ir), and
   prints DIR/lowered.jsonl's lines. *)

let () =
  let out = ref "" and work = ref "" and manuscript = ref "" and pos = ref [] in
  let spec =
    [
      ("--out", Arg.Set_string out, "DIR  the lowered project (made if missing; lowered.jsonl in it is read and kept)");
      ("--work", Arg.Set_string work, "DIR  keep the intermediate IR in DIR");
      ("--from-manuscript", Arg.Set_string manuscript, "FILE  ask for every region no row of a manuscript --llvm output passed");
    ]
  in
  let usage = "derivative <project root> (<requests.jsonl> | --from-manuscript <manuscript.jsonl>) --out DIR [--work DIR]" in
  Arg.parse spec (fun a -> pos := a :: !pos) usage;
  let requests root_args =
    match (root_args, !manuscript) with
    | [ root ], m when m <> "" -> Some (root, Derivative.requests_of_manuscript (Derivative.read_jsonl m))
    | [ root; reqs ], "" -> Some (root, List.map Derivative.request_of_json (Derivative.read_jsonl reqs))
    | _ -> None
  in
  match requests (List.rev !pos) with
  | Some (root, reqs) when !out <> "" ->
      let root = if Filename.is_relative root then Filename.concat (Sys.getcwd ()) root else root in
      let out = if Filename.is_relative !out then Filename.concat (Sys.getcwd ()) !out else !out in
      let keep = !work <> "" in
      (* absolute: clang and opt run in the project's root *)
      let work =
        if keep then (
          let w = if Filename.is_relative !work then Filename.concat (Sys.getcwd ()) !work else !work in
          ignore (Sys.command ("mkdir -p " ^ Filename.quote w));
          w)
        else Filename.temp_dir "derivative" ""
      in
      let lines = Derivative.run ~root ~out ~work reqs in
      if not keep then ignore (Sys.command ("rm -rf " ^ Filename.quote work));
      List.iter (fun j -> print_endline (Yojson.Safe.to_string j)) lines
  | _ ->
      prerr_endline ("usage: " ^ usage);
      exit 2
