import gleam/dict
import gleam/function
import gleam/int
import gleam/list
import gleam/result
import gleam/string
import simplifile

const longest_order = ["r", "v", "b", "g", "y", "o"]

pub fn execute() -> Result(String, String) {
  let assert Ok(str) = simplifile.read("input/02.txt")
  let input = string.to_graphemes(str)

  [part1(input), part2(input)]
  |> string.join("\n")
  |> Ok
}

fn mapper(char) {
  case char {
    "r" -> 0
    "o" -> 1
    "y" -> 2
    "g" -> 3
    "b" -> 4
    "v" -> 5
    _ -> panic as "only roygbv are valid letters"
  }
}

fn part1(lst) {
  let folder = fn(acc, nxt) {
    case int.modulo(mapper(nxt) - acc, 6) {
      Ok(0) -> acc + 6
      Ok(v) -> acc + v
      _ -> acc
    }
  }

  list.fold(lst, 0, folder) |> int.to_string()
}

fn part2(lst) {
  let grps = list.group(lst, function.identity)

  list.flat_map(longest_order, fn(cur) {
    dict.get(grps, cur) |> result.unwrap([])
  })
  |> part1
}
