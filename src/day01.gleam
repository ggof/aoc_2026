import gleam/dict
import gleam/int
import gleam/list
import gleam/option
import gleam/result
import gleam/string
import simplifile

pub fn execute() -> Result(String, String) {
  let input =
    simplifile.read("input/01.txt")
    |> result.replace_error("failed to open file")
  use input <- result.try(input)
  use ps <- result.try(result.all([part1(input), part2(input)]))
  Ok(string.join(ps, "\n"))
}

fn part1(input) {
  run_part(input, fn(a, b) { int.compare(b.1, a.1) })
}

fn part2(input) {
  run_part(input, fn(a, b) { int.compare(a.1, b.1) })
}

fn run_part(input, order) {
  let items =
    input
    |> string.split("\n")
    |> list.map(int.parse)
    |> result.all
    |> result.replace_error("input is not a valid list of ints")

  use nbs <- result.try(items)

  list.fold(nbs, dict.new(), fn(d, i) {
    dict.upsert(d, i, fn(o) { option.unwrap(o, 0) + 1 })
  })
  |> dict.to_list
  |> list.sort(order)
  |> list.take(3)
  |> list.map(fn(a) { a.0 })
  |> list.fold(1, int.multiply)
  |> int.to_string
  |> Ok
}
