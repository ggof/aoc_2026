import gleam/int
import gleam/list
import gleam/result
import gleam/string
import simplifile

pub fn execute() {
  let assert Ok(input) = simplifile.read("input/04.txt")
  [part1(input), part2(input)]
  |> list.map(int.to_string)
  |> string.join("\n")
  |> Ok
}

fn part1(input) {
  string.split(input, "\n")
  |> list.map(string.to_graphemes)
  |> list.map(fn(l) { #(l, shortest_prefix(l, 1)) })
  |> list.fold(0, fn(acc, cur) { acc + list.length(cur.1) })
}

fn part2(input) {
  string.replace(input, "\n", "")
  |> string.to_graphemes
  |> shortest_prefix(1)
  |> list.length
}

fn shortest_prefix(str: List(String), len: Int) -> List(String) {
  let assert [pattern, ..rest] = list.sized_chunk(str, len)
  list.try_fold(rest, pattern, fn(acc, cur) {
    case pattern_matches(acc, cur) {
      True -> Ok(replace_unknowns(acc, cur))
      False -> Error(Nil)
    }
  })
  |> result.lazy_unwrap(fn() { shortest_prefix(str, len + 1) })
}

fn replace_unknowns(pattern, lst) {
  list.zip(pattern, lst)
  |> list.map(fn(tup) {
    case tup.0, tup.1 {
      "?", b -> b
      a, _ -> a
    }
  })
  |> list.append(list.drop(pattern, list.length(lst)))
}

fn pattern_matches(la, lb) {
  list.all(list.zip(la, lb), fn(t) {
    case t.0, t.1 {
      "?", _ -> True
      _, "?" -> True
      a, b if a == b -> True
      _, _ -> False
    }
  })
}
