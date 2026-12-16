import gleam/deque
import gleam/dict
import gleam/list
import gleam/option
import gleam/result
import gleam/set
import gleam/string
import simplifile

const size = 19

type Direction {
  Top
  Right
  Bottom
  Left
}

type Edge {
  Edge(dir: Direction, cost: Int)
}

type SimplifiedRoom =
  dict.Dict(Direction, List(Edge))

type Position {
  Position(x: Int, y: Int)
}

const neighbours = [
  Position(0, -1),
  Position(1, 0),
  Position(0, 1),
  Position(-1, 0),
]

pub fn execute() {
  let assert Ok(input) = simplifile.read("input/12.txt")
  let parts = string.split(input, "\n\n\n")
  let parts =
    list.map(parts, fn(str) {
      let assert [name, recursive, mundane] = string.split(str, "\n\n")
      let name = string.slice(name, 6, 1)
      let mundane =
        mundane
        |> string.split("\n")
        |> list.map(string.to_graphemes)
        |> build_mundane()

      let recursive =
        recursive
        |> string.split("\n")
        |> list.map(string.to_graphemes)
        |> build_recursive()

      #(name, mundane, recursive)
    })
}

fn build_mundane(grid: List(List(String))) -> set.Set(Position) {
  list.index_fold(grid, set.new(), fn(acc, cur, y) {
    list.index_fold(cur, acc, fn(acc, cur, x) {
      case cur {
        "." -> set.insert(acc, Position(x, y))
        _ -> acc
      }
    })
  })
}

fn build_recursive(grid: List(List(String))) -> dict.Dict(Position, String) {
  list.index_fold(grid, dict.new(), fn(acc, cur, y) {
    list.index_fold(cur, acc, fn(acc, cur, x) {
      dict.insert(acc, Position(x, y), cur)
    })
  })
}

fn solve_mundane(
  mundane: set.Set(Position),
) -> List(#(Direction, Direction, Int)) {
  // initial positions in a mundane grid is easy
  let starts =
    [
      Position(9, 0),
      Position(18, 9),
      Position(9, 18),
      Position(0, 9),
    ]
    |> list.combination_pairs

  let paths =
    list.map(starts, fn(tup) {
      let #(a, b) = tup
      mundane_bfs(deque.from_list([[a]]), mundane, b)
    })

  let edges =
    starts
    |> list.map(fn(tup) {
      let #(a, b) = tup
      #(pos_to_edge(a), pos_to_edge(b))
    })

  list.zip(edges, paths)
  |> list.filter(fn(pair) { option.is_some(pair.1) })
  |> list.map(fn(pair) {
    let assert option.Some(lst) = pair.1
    #(pair.0.0, pair.0.1, list.length(lst))
  })
}

fn solve_recursive(
  recursive: dict.Dict(#(Int, Position), String),
  mundanes: dict.Dict(CacheKey, List(#(Edge, Edge, Int))),
) {
  todo
}

fn mundane_bfs(
  q: deque.Deque(List(Position)),
  grid: set.Set(Position),
  end: Position,
) {
  use #(p, q) <- option.then(deque.pop_front(q) |> option.from_result)
  use next <- option.then(list.first(p) |> option.from_result)

  case next == end {
    True -> option.Some(p)
    False ->
      neighbours
      |> list.map(position_add(_, next))
      |> list.filter(fn(x) { !list.contains(p, x) })
      |> list.filter(set.contains(grid, _))
      |> list.map(list.prepend(p, _))
      |> list.fold(q, deque.push_back)
      |> mundane_bfs(grid, end)
  }
}

type Key =
  #(Position, Direction, Int)

fn recurse_bfs(
  q: deque.Deque(List(Key)),
  recursed: dict.Dict(Position, String),
  mundanes: dict.Dict(String, SimplifiedRoom),
) {
  use #(p, q) <- result.try(deque.pop_front(q))
  use cur <- result.try(list.first(p))

  {
    use r <- result.try(dict.get(recursed, cur.0))
    use m <- result.try(dict.get(mundanes, r))
    let ndir = mirror(cur.1)
    use es <- result.try(dict.get(m, ndir))
    list.fold(es, q, fn(acc, e) {
      deque.push_back(acc, [
        #(pos_plus_dir(cur.0, e.dir), e.dir, e.cost + 1),
        ..p
      ])
    })
    |> Ok
  }
}

fn position_add(pa: Position, pb: Position) {
  Position(pa.x + pb.x, pa.y + pb.y)
}

fn pos_plus_dir(p: Position, d: Direction) {
  case d {
    Top -> Position(p.x, p.y - 1)
    Right -> Position(p.x + 1, p.y)
    Bottom -> Position(p.x, p.y + 1)
    Left -> Position(p.x - 1, p.y)
  }
}

fn pos_to_edge(pos) {
  case pos {
    Position(_, 0) -> Top
    Position(size, _) -> Right
    Position(_, size) -> Bottom
    Position(0, _) -> Left
    _ -> panic as "not an edge"
  }
}

fn mirror(d) {
  case d {
    Top -> Bottom
    Bottom -> Top
    Left -> Right
    Right -> Left
  }
}
