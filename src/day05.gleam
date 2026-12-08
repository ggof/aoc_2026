import gleam/int
import gleam/list
import gleam/result
import gleam/string

type Button {
  Append(nb: Int)
  MultiplyBy(nb: Int)
  DivideBy(nb: Int)
  Map(from: Int, to: Int)
  ToOctal
  BackSpace
}

pub fn execute() {
  let input = [
    Map(1, 9),
    Map(0, 7),
    BackSpace,
    MultiplyBy(6),
    MultiplyBy(9),
    Append(9),
    Append(2),
    ToOctal,
    DivideBy(3),
  ]

  let combinations = all_permutations(input)

  let totals =
    list.map(combinations, list.fold(_, 0, apply))
    |> list.unique

  int.sum(totals) |> int.to_string |> Ok
}

fn apply(acc: Int, btn: Button) -> Int {
  case btn {
    Append(nb) ->
      int.to_string(acc)
      |> string.append(int.to_string(nb))
      |> string.remove_prefix("0")
      |> str_to_int
    MultiplyBy(nb) -> acc * nb
    DivideBy(nb) -> acc / nb
    Map(from, to) ->
      int.to_string(acc)
      |> string.replace(int.to_string(from), int.to_string(to))
      |> str_to_int
    ToOctal -> int.to_base8(acc) |> str_to_int
    BackSpace -> int.to_string(acc) |> string.drop_end(1) |> str_to_int
  }
}

fn str_to_int(s) {
  int.parse(s) |> result.unwrap(0)
}

fn all_permutations(input: List(Button)) {
  let singles = list.map(input, list.wrap)
  let duets =
    list.flat_map(singles, fn(btns) {
      list.map(input, fn(btn) { [btn, ..btns] })
    })
  let triplets =
    list.flat_map(duets, fn(btns) { list.map(input, fn(btn) { [btn, ..btns] }) })

  list.append(singles, list.append(duets, triplets))
}
