import gleam/dict
import gleam/int
import gleam/list
import gleam/string
import simplifile

pub fn execute() {
  let assert Ok(input) = simplifile.read("input/03.txt")

  part1(input)
  |> Ok
}

fn part1(input: String) {
  let grid = input |> string.split("\n") |> list.map(string.to_graphemes)

  let hashes =
    list.index_fold(grid, dict.new(), fn(acc, cur, y) {
      list.index_fold(cur, acc, fn(acc, cur, x) {
        dict.insert(acc, #(x, y), cur)
      })
    })
    |> dict.filter(fn(_, v) { v == "#" })

  list.index_fold(grid, 0, fn(acc, cur, y) {
    cur
    |> list.index_map(fn(c, x) { #(#(x, y), c) })
    |> list.filter(fn(t) { t.1 == "#" })
    |> list.combination_pairs
    |> list.fold(0, fn(acc, p) {
      let y1 = p.0.0.1
      let x1 = p.0.0.0
      let x2 = p.1.0.0
      let y2 = y1 + { x2 - x1 }
      let is_square =
        [#(x1, y2), #(x2, y2)]
        |> list.all(dict.has_key(hashes, _))

      case is_square {
        True -> acc + 1
        False -> acc
      }
    })
    |> int.add(acc)
  })
  |> int.to_string
}
