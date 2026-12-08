(* derivative: lowers the regions no calc row passed to C ABI functions, with LLVM's code extractor.

   For each C file with regions to lower, the file is compiled to LLVM IR as Xipe Totec's C adapter builds
   it (UBSan's checks and LLVM's coverage in it, -fno-wrapv), with -O0 but without optnone and with the
   values' names kept, and mem2reg is run (values in registers: a region's inputs become arguments by value).
   A region (lines and columns, as llvm-cov gives them) becomes the blocks whose debug locations all lie in
   it; `opt -passes=extract-blocks` turns them into a function in place, the whole module kept (the
   coverage counters and UBSan's handlers stay where they are). The new functions are made visible and
   named after the region (`xt_<function>_<line>_<column>`); the values that leave the region are outputs
   (pointers), and a region with several exits returns which one it took.

   The output directory is a project of its own for Xipe Totec (language llvm_ir): one `.ll` per C file and
   `lowered.jsonl`, one line per region, keyed by (region, body_hash, layer): a region already there is
   not lowered again (Chicomecoatl's record R37). *)

module J = Yojson.Safe
module U = Yojson.Safe.Util

let layer = "llvm_ir"

(* ------------------------------------------------------------ requests *)

type request = {
  region : string;  (* "<source>#<byte offset>" *)
  source : string;  (* relative to the project *)
  func : string;
  start : int * int;  (* line, column, from 1 *)
  stop : int * int;  (* exclusive *)
  body_hash : string option;
}

let pair j = match U.to_list j with [ a; b ] -> (U.to_int a, U.to_int b) | _ -> failwith "not a [line, column]"

let request_of_json j =
  {
    region = U.member "region" j |> U.to_string;
    source = U.member "source" j |> U.to_string;
    func = U.member "function" j |> U.to_string;
    start = pair (U.member "start" j);
    stop = pair (U.member "end" j);
    body_hash = U.member "body_hash" j |> U.to_string_option;
  }

let json_of_request r : (string * J.t) list =
  [
    ("region", `String r.region);
    ("source", `String r.source);
    ("function", `String r.func);
    ("start", `List [ `Int (fst r.start); `Int (snd r.start) ]);
    ("end", `List [ `Int (fst r.stop); `Int (snd r.stop) ]);
    ("body_hash", match r.body_hash with Some h -> `String h | None -> `Null);
  ]

let read_jsonl path =
  In_channel.with_open_text path In_channel.input_lines |> List.filter (fun l -> String.trim l <> "") |> List.map J.from_string

(* The regions no row of a manuscript --llvm output passed: a region with count 0 in every row that has
   coverage (for trying derivative without Chicomecoatl: its seeding writes the requests). *)
let requests_of_manuscript (rows : J.t list) : request list =
  let seen = Hashtbl.create 64 and order = ref [] in
  List.iter
    (fun row ->
      match U.member "coverage" row with
      | `List files ->
          List.iter
            (fun f ->
              let source = U.member "source" f |> U.to_string in
              List.iter
                (fun r ->
                  let off = U.member "offset" r |> U.to_int in
                  let key = Printf.sprintf "%s#%d" source off in
                  let req =
                    { region = key; source; func = U.member "function" r |> U.to_string; start = pair (U.member "start" r); stop = pair (U.member "end" r); body_hash = None }
                  in
                  let count = U.member "count" r |> U.to_int in
                  match Hashtbl.find_opt seen (key, req.func) with
                  | None -> Hashtbl.add seen (key, req.func) (req, count); order := (key, req.func) :: !order
                  | Some (q, c) -> Hashtbl.replace seen (key, req.func) (q, c + count))
                (U.member "regions" f |> U.to_list))
            files
      | _ -> ())
    rows;
  List.rev !order |> List.filter_map (fun k -> match Hashtbl.find seen k with r, 0 -> Some r | _ -> None)

(* ------------------------------------------------------------ results *)

type exit = { value : int; target : string; at : (int * int) option }

type outcome =
  | Lowered of { name : string; signature : string; params : string list; outputs : int list; exits : exit list; whole : bool }
  | Within of string  (* the region lies in another region lowered: its blocks are in that function *)
  | Stopped of string  (* why it cannot be lowered (stop_reason unextractable) *)

let json_of_result (r : request) (o : outcome) : J.t =
  let key = json_of_request r @ [ ("layer", `String layer) ] in
  let rest =
    match o with
    | Lowered l ->
        [
          ("state", `String "lowered");
          ("module", `String (Filename.remove_extension r.source));
          ("lowered_as", `String l.name);
          ("signature", `String l.signature);
          ("params", `List (List.map (fun p -> `String p) l.params));
          ("outputs", `List (List.map (fun i -> `Int i) l.outputs));
          ( "exits",
            `List
              (List.map
                 (fun e ->
                   `Assoc
                     ([ ("value", `Int e.value); ("to", `String e.target) ]
                     @ match e.at with Some (l, c) -> [ ("at", `List [ `Int l; `Int c ]) ] | None -> []))
                 l.exits) );
          ("whole_function", `Bool l.whole);
        ]
    | Within outer -> [ ("state", `String "lowered"); ("within", `String outer) ]
    | Stopped why -> [ ("state", `String "stopped"); ("stop_reason", `String "unextractable"); ("detail", `String why) ]
  in
  `Assoc (key @ rest)

(* ------------------------------------------------------------ commands *)

let run_cmd ?cwd argv =
  let argv = Array.of_list argv in
  let cmd = String.concat " " (Array.to_list (Array.map Filename.quote argv)) in
  let cmd = match cwd with Some d -> "cd " ^ Filename.quote d ^ " && " ^ cmd | None -> cmd in
  let ic = Unix.open_process_in (cmd ^ " 2>&1") in
  let out = In_channel.input_all ic in
  match Unix.close_process_in ic with Unix.WEXITED 0 -> Ok out | _ -> Error (String.trim out)

let compile_flags root =
  let path = Filename.concat root "compile_flags.txt" in
  if Sys.file_exists path then
    In_channel.with_open_text path In_channel.input_lines |> List.map String.trim |> List.filter (( <> ) "")
  else []

(* the IR Xipe Totec's C build would make, -O0 without optnone, names kept, values in registers *)
let ir_flags =
  [ "-O0"; "-Xclang"; "-disable-O0-optnone"; "-g"; "-fno-discard-value-names"; "-fno-wrapv"; "-fsanitize=undefined";
    "-fprofile-instr-generate"; "-fcoverage-mapping"; "-Wno-unused-command-line-argument"; "-S"; "-emit-llvm" ]

(* ------------------------------------------------------------ blocks *)

let block_name b = Llvm.value_name (Llvm.value_of_block b)

let locations b =
  Llvm.fold_left_instrs
    (fun acc i ->
      match Llvm_debuginfo.instr_get_debug_loc i with
      | Some loc ->
          let l = Llvm_debuginfo.di_location_get_line ~location:loc and c = Llvm_debuginfo.di_location_get_column ~location:loc in
          if l > 0 then (l, c) :: acc else acc
      | None -> acc)
    [] b

let successors b = match Llvm.block_terminator b with Some t -> Array.to_list (Llvm.successors t) | None -> []

let blocks f = Llvm.fold_left_blocks (fun acc b -> b :: acc) [] f |> List.rev

(* the predecessors of each block of f, by name *)
let predecessors f =
  let tbl = Hashtbl.create 16 in
  List.iter (fun b -> List.iter (fun s -> Hashtbl.add tbl (block_name s) (block_name b)) (successors b)) (blocks f);
  fun name -> Hashtbl.find_all tbl name

(* The blocks of the region: those with debug locations, all in [start, stop); then, until nothing changes,
   those without any whose predecessors are all in the set (a check's continuation). *)
let region_blocks f (r : request) =
  let inside loc = compare loc r.start >= 0 && compare loc r.stop < 0 in
  let all = blocks f in
  let preds = predecessors f in
  let chosen = Hashtbl.create 16 in
  List.iter (fun b -> match locations b with [] -> () | locs -> if List.for_all inside locs then Hashtbl.replace chosen (block_name b) ()) all;
  let changed = ref true in
  while !changed do
    changed := false;
    List.iter
      (fun b ->
        let n = block_name b in
        if (not (Hashtbl.mem chosen n)) && locations b = [] then
          match preds n with
          | [] -> ()
          | ps -> if List.for_all (Hashtbl.mem chosen) ps then (Hashtbl.replace chosen n (); changed := true))
      all
  done;
  List.filter (fun b -> Hashtbl.mem chosen (block_name b)) all |> List.map block_name

(* The entries of a set of blocks: those the function starts with or reached from outside the set. *)
let entries f names =
  let preds = predecessors f in
  let first = block_name (Llvm.entry_block f) in
  List.filter (fun n -> n = first || List.exists (fun p -> not (List.mem p names)) (preds n)) names

(* ------------------------------------------------------------ C spellings *)

let spell ty =
  match Llvm.classify_type ty with
  | Llvm.TypeKind.Void -> Some "void"
  | Llvm.TypeKind.Integer -> (
      match Llvm.integer_bitwidth ty with 1 -> Some "bool" | 8 -> Some "int8_t" | 16 -> Some "int16_t" | 32 -> Some "int" | 64 -> Some "int64_t" | _ -> None)
  | Llvm.TypeKind.Float -> Some "float"
  | Llvm.TypeKind.Double -> Some "double"
  | _ -> None

(* the type stored through an output pointer (its pointee) *)
let stored_type p =
  Llvm.fold_left_uses
    (fun acc u ->
      match acc with
      | Some _ -> acc
      | None ->
          let i = Llvm.user u in
          if Llvm.instr_opcode i = Llvm.Opcode.Store && Llvm.operand i 1 == p then Some (Llvm.type_of (Llvm.operand i 0)) else None)
    None p

(* the C spelling of f's type, with its outputs, or why not *)
let return_type f =
  List.fold_left
    (fun acc b ->
      match (acc, Llvm.block_terminator b) with
      | Some _, _ -> acc
      | None, Some t when Llvm.instr_opcode t = Llvm.Opcode.Ret ->
          Some (if Llvm.num_operands t = 0 then Llvm.void_type (Llvm.type_context (Llvm.type_of f)) else Llvm.type_of (Llvm.operand t 0))
      | None, _ -> None)
    None (blocks f)

let signature f =
  match Option.bind (return_type f) spell with
  | None -> Error "its return is not a type the seam takes"
  | Some ret -> (
      let ps = Array.to_list (Llvm.params f) in
      let spelled =
        List.mapi
          (fun i p ->
            let ty = Llvm.type_of p in
            match Llvm.classify_type ty with
            | Llvm.TypeKind.Pointer -> (
                match stored_type p with
                | Some t -> ( match spell t with Some s when s <> "void" -> Ok (s ^ " *", Some i) | _ -> Error "an output of a type the seam does not take")
                | None -> Error "a pointer comes into the region (memory the region reads)")
            | _ -> ( match spell ty with Some s when s <> "void" -> Ok (s, None) | _ -> Error "an input of a type the seam does not take"))
          ps
      in
      match List.find_map (function Error e -> Some e | Ok _ -> None) spelled with
      | Some e -> Error e
      | None ->
          let ok = List.filter_map (function Ok x -> Some x | Error _ -> None) spelled in
          let params = match ok with [] -> "void" | _ -> String.concat ", " (List.map fst ok) in
          Ok (Printf.sprintf "%s (%s)" ret params, List.filter_map snd ok))

(* the parameters' names, as the source has them where mem2reg kept them (`s.0` -> `s`; an output `s.1.out`
   -> `s`); "" where none *)
let param_names f =
  Array.to_list (Llvm.params f)
  |> List.map (fun p ->
         let n = Llvm.value_name p in
         let n = if String.ends_with ~suffix:".out" n then String.sub n 0 (String.length n - 4) else n in
         match String.index_opt n '.' with Some i -> String.sub n 0 i | None -> n)

(* which exit each value the extracted function returns leads to, from its call in the original *)
let exits m g =
  let first_loc b = match List.rev (locations b) with l :: _ -> Some l | [] -> None in
  ignore m;
  Llvm.fold_left_uses
    (fun acc u ->
      let call = Llvm.user u in
      Llvm.fold_left_uses
        (fun acc u2 ->
          let t = Llvm.user u2 in
          match Llvm.instr_opcode t with
          | Llvm.Opcode.Br when Llvm.num_operands t = 3 ->
              (* br i1 %c, label %then, label %else: true is successor 0 *)
              let s0 = Llvm.successor t 0 and s1 = Llvm.successor t 1 in
              acc @ [ { value = 1; target = block_name s0; at = first_loc s0 }; { value = 0; target = block_name s1; at = first_loc s1 } ]
          | Llvm.Opcode.Switch ->
              let n = Array.length (Llvm.successors t) in
              acc
              @ List.init n (fun k ->
                    let s = Llvm.successor t k in
                    let value = if k = 0 then -1 else match Llvm.int64_of_const (Llvm.operand t (2 * k)) with Some v -> Int64.to_int v | None -> k - 1 in
                    { value; target = block_name s; at = first_loc s })
          | _ -> acc)
        acc call)
    [] g

(* ------------------------------------------------------------ one file *)

let parse_ir ctx path = Llvm_irreader.parse_ir ctx (Llvm.MemoryBuffer.of_file path)

(* plan the requests of one file over its IR: the block sets, regions within others, and what stops *)
let plan_file m (reqs : request list) =
  let sets =
    List.map
      (fun r ->
        match Llvm.lookup_function r.func m with
        | None -> (r, Error ("no function " ^ r.func ^ " in the IR"))
        | Some f -> (
            match region_blocks f r with
            | [] -> (r, Error "no instructions at the region")
            | names -> (
                let first = block_name (Llvm.entry_block f) in
                if List.mem first names then (r, Ok (`Whole f))
                else
                  match entries f names with
                  | [ entry ] -> (r, Ok (`Blocks (f, entry :: List.filter (( <> ) entry) names)))
                  | es -> (r, Error (Printf.sprintf "the region is entered at %d blocks (%s)" (List.length es) (String.concat ", " es))))))
      reqs
  in
  (* a region whose blocks lie in another's: within it *)
  let blocks_of = function `Blocks (f, ns) -> Some (Llvm.value_name f, ns) | `Whole f -> Some (Llvm.value_name f, List.map block_name (blocks f)) in
  List.map
    (fun (r, s) ->
      match s with
      | Error e -> (r, `Stop e)
      | Ok set -> (
          let mine = blocks_of set in
          let outer =
            List.find_opt
              (fun (q, s2) ->
                q.region <> r.region
                &&
                match (mine, s2) with
                | Some (fn, ns), Ok set2 -> (
                    match blocks_of set2 with
                    | Some (fn2, ns2) -> fn = fn2 && List.length ns2 > List.length ns && List.for_all (fun n -> List.mem n ns2) ns
                    | None -> false)
                | _ -> false)
              sets
          in
          match (outer, set) with
          | Some (q, _), _ -> (r, `Within q.region)
          | None, `Whole f -> (r, `Whole f)
          | None, `Blocks (f, ns) -> (r, `Extract (f, ns))))
    sets

let name_for (r : request) = Printf.sprintf "xt_%s_%d_%d" r.func (fst r.start) (snd r.start)

(* lower the requests of one C file into out/<source>.ll; the outcome of each request *)
let lower_file ~root ~work ~out (source : string) (reqs : request list) : (request * outcome) list =
  let stem = Filename.remove_extension source in
  let flat = String.map (fun c -> if c = '/' then '_' else c) stem in
  let raw = Filename.concat work (flat ^ ".raw.ll") and ssa = Filename.concat work (flat ^ ".ssa.ll") in
  let ext = Filename.concat work (flat ^ ".ext.ll") and listf = Filename.concat work (flat ^ ".blocks") in
  let stop_all why = List.map (fun r -> (r, Stopped why)) reqs in
  match run_cmd ~cwd:root ([ "clang" ] @ ir_flags @ compile_flags root @ [ "-o"; raw; source ]) with
  | Error e -> stop_all ("clang: " ^ e)
  | Ok _ -> (
      match run_cmd [ "opt"; "-passes=mem2reg"; "-S"; "-o"; ssa; raw ] with
      | Error e -> stop_all ("opt mem2reg: " ^ e)
      | Ok _ -> (
          let ctx = Llvm.create_context () in
          let m = parse_ir ctx ssa in
          let planned = plan_file m reqs in
          let to_extract = List.filter_map (function r, `Extract (f, ns) -> Some (r, Llvm.value_name f, ns) | _ -> None) planned in
          Out_channel.with_open_text listf (fun oc ->
              List.iter (fun (_, fn, ns) -> Printf.fprintf oc "%s %s\n" fn (String.concat ";" ns)) to_extract);
          let extracted =
            if to_extract = [] then Ok ssa
            else run_cmd [ "opt"; "-passes=extract-blocks"; "-extract-blocks-file=" ^ listf; "-S"; "-o"; ext; ssa ] |> Result.map (fun _ -> ext)
          in
          match extracted with
          | Error e -> stop_all ("opt extract-blocks: " ^ e)
          | Ok path ->
              let ctx2 = Llvm.create_context () in
              let m2 = parse_ir ctx2 path in
              let originals = List.map (fun (r, _) -> r.func) planned in
              (* the extracted function of a region: named <function>.<its entry block>, entered at that block *)
              let extracted_for fn entry =
                Llvm.fold_left_functions
                  (fun acc g ->
                    match acc with
                    | Some _ -> acc
                    | None ->
                        let n = Llvm.value_name g in
                        if String.starts_with ~prefix:(fn ^ ".") n && not (List.mem n originals) then
                          match blocks g with
                          | root :: _ -> ( match successors root with s :: _ when block_name s = entry -> Some g | _ -> None)
                          | [] -> None
                        else None)
                  None m2
              in
              let expose g name =
                Llvm.set_linkage Llvm.Linkage.External g;
                Llvm.set_visibility Llvm.Visibility.Default g;
                if name <> Llvm.value_name g then Llvm.set_value_name name g
              in
              let results =
                List.map
                  (fun (r, p) ->
                    match p with
                    | `Stop why -> (r, Stopped why)
                    | `Within outer -> (r, Within outer)
                    | `Whole _ -> (
                        match Llvm.lookup_function r.func m2 with
                        | None -> (r, Stopped "the function is gone after extraction")
                        | Some g -> (
                            match signature g with
                            | Error e -> (r, Stopped e)
                            | Ok (sg, outs) ->
                                expose g (Llvm.value_name g);
                                (r, Lowered { name = r.func; signature = sg; params = param_names g; outputs = outs; exits = []; whole = true })))
                    | `Extract (_, entry :: _) -> (
                        match extracted_for r.func entry with
                        | None -> (r, Stopped "the code extractor made no function of the region")
                        | Some g -> (
                            let ex = exits m2 g in
                            match signature g with
                            | Error e -> (r, Stopped e)
                            | Ok (sg, outs) ->
                                expose g (name_for r);
                                (r, Lowered { name = name_for r; signature = sg; params = param_names g; outputs = outs; exits = ex; whole = false })))
                    | `Extract (_, []) -> (r, Stopped "no blocks"))
                  planned
              in
              let dest = Filename.concat out (stem ^ ".ll") in
              ignore (run_cmd [ "mkdir"; "-p"; Filename.dirname dest ]);
              Llvm.print_module dest m2;
              results))

(* ------------------------------------------------------------ the whole of it *)

let key_of j = (U.member "region" j |> U.to_string, U.member "body_hash" j |> U.to_string_option, U.member "layer" j |> U.to_string)

(* Lower `requests` into `out` (a project for Xipe Totec). Requests already in out/lowered.jsonl with the same
   (region, body_hash, layer) are not lowered again (their line kept, their region extracted again when the
   file is rebuilt, the same way). Returns the lines of lowered.jsonl. *)
let run ~root ~out ~work (requests : request list) : J.t list =
  let record = Filename.concat out "lowered.jsonl" in
  let previous = if Sys.file_exists record then read_jsonl record else [] in
  let prev_keys = List.map key_of previous in
  let fresh = List.filter (fun r -> not (List.mem (r.region, r.body_hash, layer) prev_keys)) requests in
  (* a region asked again with another body replaces its old line *)
  let previous = List.filter (fun j -> let reg, _, _ = key_of j in not (List.exists (fun r -> r.region = reg) fresh)) previous in
  let all = List.map request_of_json previous @ fresh in
  ignore (run_cmd [ "mkdir"; "-p"; out ]);
  let sources = List.sort_uniq compare (List.map (fun r -> r.source) all) in
  let results =
    List.concat_map (fun s -> lower_file ~root ~work ~out s (List.filter (fun r -> r.source = s) all)) sources
  in
  let lines = List.map (fun (r, o) -> json_of_result r o) results in
  Out_channel.with_open_text record (fun oc -> List.iter (fun j -> output_string oc (J.to_string j ^ "\n")) lines);
  lines
