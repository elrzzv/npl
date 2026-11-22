type 'a tree = Empty | Node of 'a tree * 'a * 'a tree

let rec insert t v =
  match t with
  | Empty -> Node (Empty, v, Empty)
  | Node (l, x, r) ->
      if v < x then Node (insert l v, x, r)
      else if v > x then Node (l, x, insert r v)
      else t

let of_list values = List.fold_left insert Empty values

(* Обходим слева направо, накапливая элементы в обратном порядке. *)
let inorder_rec t =
  let rec walk t acc =
    match t with
    | Empty -> acc
    | Node (l, v, r) ->
        let acc = walk l acc in
        walk r (v :: acc)
  in
  List.rev (walk t [])

let inorder_iter t =
  let stack = Stack.create () in
  let acc = ref [] in
  let current = ref t in
  (* Спускаемся влево, затем берём узел из стека и идём вправо. *)
  while !current <> Empty || not (Stack.is_empty stack) do
    match !current with
    | Node (l, v, r) ->
        Stack.push (v, r) stack;
        current := l
    | Empty ->
        let v, r = Stack.pop stack in
        acc := v :: !acc;
        current := r
  done;
  List.rev !acc

let rec is_sorted = function
  | [] | [_] -> true
  | a :: (b :: _ as t) -> a <= b && is_sorted t

let take_first n l =
  let rec go k acc = function
    | x :: xs when k > 0 -> go (k - 1) (x :: acc) xs
    | _ -> List.rev acc
  in
  go n [] l

let last10 l = take_first 10 (List.rev l) |> List.rev

let avg_time_ms reps f =
  let t0 = Sys.time () in
  for _ = 1 to reps do
    ignore (f ())
  done;
  let t1 = Sys.time () in
  (t1 -. t0) *. 1000.0 /. float_of_int reps

let show xs = "[" ^ String.concat "; " (List.map string_of_int xs) ^ "]"

let () =
  let n = 100_000 in
  let st = Random.State.make [| 20240101 |] in
  let values = List.init n (fun _ -> Random.State.int st 100_000_000) in

  let tree = of_list values in
  let rec_ex = inorder_rec tree in
  let iter_ex = inorder_iter tree in

  let expected = List.sort_uniq compare values in
  let ok = rec_ex = iter_ex && rec_ex = expected && is_sorted rec_ex in
  let rec_ms = avg_time_ms 50 (fun () -> inorder_rec tree) in
  let iter_ms = avg_time_ms 50 (fun () -> inorder_iter tree) in

  Printf.printf "BST: %d random values, %d unique nodes\n" n (List.length expected);
  Printf.printf "-------------------------------\n";
  Printf.printf "Recursive in-order: %d elements, %.3f ms\n"
    (List.length rec_ex) rec_ms;
  Printf.printf "  First 10: %s\n" (show (take_first 10 rec_ex));
  Printf.printf "  Last 10:  %s\n" (show (last10 rec_ex));
  Printf.printf "-------------------------------\n";
  Printf.printf "Iterative in-order: %d elements, %.3f ms\n"
    (List.length iter_ex) iter_ms;
  Printf.printf "  First 10: %s\n" (show (take_first 10 iter_ex));
  Printf.printf "  Last 10:  %s\n" (show (last10 iter_ex));
  Printf.printf "-------------------------------\n";
  Printf.printf "CHECK: matching results, sorted, all unique values present -- %s\n"
    (if ok then "OK" else "FAIL");
  if not ok then exit 1
