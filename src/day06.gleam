import gleam/dict
import gleam/int
import gleam/list
import gleam/result
import gleam/set
import gleam/string
import position
import simplifile

fn complete_grid(input) {
  let set_folder = fn(k, acc, cur) {
    let ps = dict.get(acc, cur) |> result.unwrap(set.new()) |> set.insert(k)
    dict.insert(acc, cur, ps)
  }
  let folder = fn(acc, k, v) {
    set.fold(v, acc, fn(acc, cur) { set_folder(k, acc, cur) })
  }
  dict.fold(input, input, folder)
}

fn find_start(input) {
  let assert [#(v, _), ..] =
    dict.filter(input, fn(_, v) { set.size(v) == 2 }) |> dict.to_list
  v
}

fn head_row(acc, grid) {
  let assert [cur, ..] = acc
  let nbs =
    must_get(grid, cur)
    |> set.filter(fn(x) { !list.contains(acc, x) })
    |> set.to_list

  let only_two_neighbors =
    list.find(nbs, fn(x) { set.size(must_get(grid, x)) == 2 })

  case only_two_neighbors {
    Ok(v) -> [v, ..acc]
    Error(_) -> {
      let assert Ok(v) =
        list.find(nbs, fn(x) { set.size(must_get(grid, x)) == 3 })
      head_row([v, ..acc], grid)
    }
  }
}

fn not_visited(rows, item) {
  list.find(rows, list.contains(_, item)) |> result.is_error
}

fn tail_row(grid, rows) {
  let mapper = fn(x) {
    let assert [hd, ..] = set.filter(x, not_visited(rows, _)) |> set.to_list
    hd
  }

  let assert [fst, ..] = rows
  list.map(fst, must_get(grid, _)) |> list.map(mapper)
}

fn apply(grid, i, rows) {
  case i == 0 {
    True -> rows
    False -> apply(grid, i - 1, [tail_row(grid, rows), ..rows])
  }
}

fn build_grid(input) {
  let fst = find_start(input) |> list.wrap |> head_row(input)
  let size = list.length(fst)
  apply(input, size - 1, [fst])
}

pub fn execute() {
  let folder = fn(acc, line) {
    let assert [k, vs] = string.split(line, on: "-")
    let k = must_parse(k)
    let vs = string.split(vs, ",") |> list.map(must_parse)
    dict.insert(acc, k, set.from_list(vs))
  }

  let assert Ok(input) =
    simplifile.read("input/06.txt") |> result.map(string.trim_end)
  let grid =
    input
    |> string.split("\n")
    |> list.fold(dict.new(), folder)
    |> complete_grid
    |> build_grid
  let size = list.length(grid)
  let half = size / 2
  let assert [col, ..] = list.drop(grid, half)
  let assert [item, ..] = list.drop(col, half)
  [part1(grid), part2(grid)] |> string.join("\n") |> Ok
}

fn must_parse(s) {
  let assert Ok(x) = int.parse(s)
  x
}

fn must_get(d, k) {
  let assert Ok(v) = dict.get(d, k)
  v
}

fn to_grid(lst) {
  list.index_fold(lst, dict.new(), fn(acc, cur, y) {
    list.index_fold(cur, acc, fn(acc, cur, x) {
      dict.insert(acc, cur, position.Position(x, y))
    })
  })
}

fn part1(grid) {
  let size = list.length(grid)
  let half = size / 2
  let assert [col, ..] = list.drop(grid, half)
  let assert [item, ..] = list.drop(col, half)
  int.to_string(item)
}

fn part2(grid) {
  let grid = to_grid(grid)
  let assert Ok(p1) = dict.get(grid, 1)
  let assert Ok(p2026) = dict.get(grid, 2026)
  let p2026t =
    position.difference(
      p2026,
      position.difference(p1, position.Position(47, 30)),
    )
  int.to_string(p2026t.x) <> "," <> int.to_string(p2026t.y)
}
