import gleam/deque
import gleam/int
import gleam/list
import gleam/set
import gleam/string
import simplifile

const neighbours = [
  Position(0, -1),
  Position(1, 0),
  Position(0, 1),
  Position(-1, 0),
]

type Position {
  Position(x: Int, y: Int)
}

type State {
  State(next: Position, visited: List(Position))
}

type GridState {
  GridState(
    grid: set.Set(Position),
    starts: List(Position),
    stops: List(Position),
  )
}

pub fn execute() {
  let assert Ok(input) = simplifile.read("input/10.txt")
  let parts = string.split(input, "\n\n")
  let grids =
    list.map(parts, string.split(_, "\n"))
    |> list.map(list.map(_, string.to_graphemes))

  part1(grids)
  |> int.to_string
  |> Ok
}

fn part1(grids) {
  let states = grids |> list.map(build)

  list.fold(states, 1, fn(acc, state) {
    let assert Ok(pairs) = list.strict_zip(state.starts, state.stops)

    pairs
    |> list.map(fn(p) {
      bfs(state.grid, p.1, deque.from_list([State(p.0, [])]))
    })
    |> list.map(list.length)
    |> int.sum
    |> int.multiply(acc)
  })
}

fn build(grid: List(List(String))) -> GridState {
  list.index_fold(grid, GridState(set.new(), [], []), fn(acc, cur, y) {
    list.index_fold(cur, acc, fn(acc, cur, x) {
      case cur {
        "." -> GridState(..acc, grid: set.insert(acc.grid, Position(x, y)))
        "@" -> GridState(..acc, starts: [Position(x, y), ..acc.starts])
        "S" ->
          GridState(..acc, grid: set.insert(acc.grid, Position(x, y)), stops: [
            Position(x, y),
            ..acc.stops
          ])
        _ -> acc
      }
    })
  })
}

fn bfs(grid: set.Set(Position), end: Position, q: deque.Deque(State)) {
  let assert Ok(#(state, q)) = deque.pop_front(q)

  case state.next == end {
    True -> state.visited
    False -> {
      let q =
        neighbours
        |> list.map(position_add(_, state.next))
        |> list.filter(fn(p) { !list.contains(state.visited, p) })
        |> list.filter(set.contains(grid, _))
        |> list.map(fn(p) { State(p, [p, ..state.visited]) })
        |> list.fold(q, deque.push_back)

      bfs(grid, end, q)
    }
  }
}

fn position_add(pa: Position, pb: Position) {
  Position(pa.x + pb.x, pa.y + pb.y)
}
