(* derivative over test/fixture/ (clang and opt from the dev shell): regions as manuscript --llvm and
   seeding give them, lowered into a temp dir. *)

let failures = ref 0
let check what expected got =
  if expected <> got then (
    incr failures;
    Printf.eprintf "FAIL %s\n  expected: %s\n  got:      %s\n" what expected got)

let req region source func (l1, c1) (l2, c2) =
  { Derivative.region; source; func; start = (l1, c1); stop = (l2, c2); body_hash = Some "h" }

let field k j = match Yojson.Safe.Util.member k j with `Null -> "-" | `String s -> s | v -> Yojson.Safe.to_string v

let show j =
  String.concat " "
    (List.map (fun k -> field k j) [ "region"; "state"; "lowered_as"; "within"; "signature"; "params"; "outputs"; "exits" ])

(* the requests manuscript's output makes: regions with no count in any row *)
let () =
  let row counts =
    Yojson.Safe.from_string
      (Printf.sprintf
         {|{"call":"c","outcome":"recorded","coverage":[{"source":"src/t.c","regions":[
            {"function":"clamp","start":[3,5],"end":[3,14],"offset":53,"end_offset":62,"count":%d},
            {"function":"clamp","start":[5,5],"end":[5,14],"offset":82,"end_offset":91,"count":%d}]}]}|}
         (fst counts) (snd counts))
  in
  let reqs = Derivative.requests_of_manuscript [ row (0, 0); row (0, 1) ] in
  check "from manuscript" "src/t.c#53" (String.concat "," (List.map (fun (r : Derivative.request) -> r.region) reqs))

let () =
  let root = Filename.concat (Sys.getcwd ()) "fixture" in
  let out = Filename.temp_dir "derivative_out" "" and work = Filename.temp_dir "derivative_work" "" in
  let reqs =
    [
      req "src/t.c#53" "src/t.c" "clamp" (3, 5) (3, 14);
      req "src/t.c#0" "src/t.c" "clamp" (1, 34) (7, 2);
      req "src/t.c#168" "src/t.c" "acc" (11, 31) (16, 4);
      req "src/t.c#196" "src/t.c" "acc" (13, 7) (13, 13);
      req "src/two.c#60" "src/two.c" "two" (3, 14) (8, 4);
      req "src/two.c#9" "src/two.c" "nothere" (3, 14) (8, 4);
    ]
  in
  let lines = Derivative.run ~root ~out ~work reqs in
  check "lowered"
    (String.concat "\n"
       [
         {|src/t.c#53 lowered - src/t.c#0 - - - -|};
         {|src/t.c#0 lowered clamp - int (int, int, int) ["lo","hi","x"] [] []|};
         {|src/t.c#168 lowered xt_acc_11_31 - void (int, int, int *) ["i","s","s"] [2] []|};
         {|src/t.c#196 lowered - src/t.c#168 - - - -|};
         {|src/two.c#60 lowered xt_two_3_14 - bool (int, int, int *, int *) ["a","b","",""] [2,3] [{"value":1,"to":"return","at":[10,1]},{"value":0,"to":"if.end4","at":[9,12]}]|};
         {|src/two.c#9 stopped - - - - - -|};
       ])
    (String.concat "\n" (List.map show lines));
  check "the record kept" "6" (string_of_int (List.length (Derivative.read_jsonl (Filename.concat out "lowered.jsonl"))));
  (* asked again: nothing lowered again, the same lines *)
  let again = Derivative.run ~root ~out ~work [ req "src/t.c#53" "src/t.c" "clamp" (3, 5) (3, 14) ] in
  check "again" (String.concat "\n" (List.map show lines)) (String.concat "\n" (List.map show again));
  check "the IR written" "true" (string_of_bool (Sys.file_exists (Filename.concat out "src/two.ll")))

let () =
  if !failures > 0 then exit 1;
  print_endline "derivative: all checks passed"
