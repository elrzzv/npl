type 'a tree = Empty | Node of 'a tree * 'a * 'a tree

let rec insert t v =
  match t with
  | Empty -> Node (Empty, v, Empty)
  | Node (l, x, r) ->
      if v < x then Node (insert l v, x, r)
      else if v > x then Node (l, x, insert r v)
      else t

let of_list values = List.fold_left insert Empty values

let rec inorder_rec t acc =
  match t with
  | Empty -> acc
  | Node (l, v, r) -> inorder_rec l (v :: inorder_rec r acc)

let inorder_iter t =
  let stack = Stack.create () in
  let acc = ref [] in
  let rec descend = function
    | Empty -> ()
    | Node (l, v, r) ->
        Stack.push (v, r) stack;
        descend l
  in
  descend t;
  while not (Stack.is_empty stack) do
    let v, r = Stack.pop stack in
    acc := v :: !acc;
    descend r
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
  let t0 = Unix.gettimeofday () in
  for _ = 1 to reps do
    ignore (f ())
  done;
  let t1 = Unix.gettimeofday () in
  (t1 -. t0) *. 1000.0 /. float_of_int reps

let show xs = "[" ^ String.concat "; " (List.map string_of_int xs) ^ "]"

let () =
  let n = 100_000 in
  let st = Random.State.make [| 20240101 |] in
  let values = List.init n (fun _ -> Random.State.int st 100_000_000) in

  let tree = of_list values in
  let rec_ex = inorder_rec tree [] in
  let iter_ex = inorder_iter tree in

  let rec_ms = avg_time_ms 50 (fun () -> ignore (inorder_rec tree [])) in
  let iter_ms = avg_time_ms 50 (fun () -> ignore (inorder_iter tree)) in

  Printf.printf "Дерево BST из %d случайных значений.\n" n;
  Printf.printf "Рекурсивный in-order: %d элементов, время %.3f мс\n"
    (List.length rec_ex) rec_ms;
  Printf.printf "  первые 10: %s\n" (show (take_first 10 rec_ex));
  Printf.printf "  последние 10: %s\n" (show (last10 rec_ex));
  Printf.printf "  отсортирован: %s\n" (if is_sorted rec_ex then "OK" else "FAIL");
  Printf.printf "Итеративный (явный стек): %d элементов, время %.3f мс\n"
    (List.length iter_ex) iter_ms;
  Printf.printf "  первые 10: %s\n" (show (take_first 10 iter_ex));
  Printf.printf "  последние 10: %s\n" (show (last10 iter_ex));
  Printf.printf "  отсортирован: %s\n" (if is_sorted iter_ex then "OK" else "FAIL");
  Printf.printf "Результаты совпадают: %s\n" (if rec_ex = iter_ex then "OK" else "FAIL");
  Printf.printf "Ускорение: %.2fx\n" (rec_ms /. iter_ms)