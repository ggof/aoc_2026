import gleam/int
import gleam/list
import gleam/string
import simplifile

pub fn execute() {
  let assert Ok(content) = simplifile.read("input/08.txt")
  let lines = string.split(content, "\n") |> list.map(string.split(_, " "))
  let assert [[_, seed], [_, _, start], [_, _, len]] = lines
  let assert Ok(start) = int.parse(start)
  let assert Ok(len) = int.parse(len)

  grow_until(start + len, seed, 1)
  |> Ok
}

fn grow_until(total: Int, seed: String, iteration: Int) {
  // grow the seed
  let next =
    seed
    |> string.slice(iteration - 1, iteration)
    |> string.reverse

  let seed = string.append(seed, next)

  case string.length(seed) < total {
    False -> seed
    True -> grow_until(total, seed, iteration + 1)
  }
}
