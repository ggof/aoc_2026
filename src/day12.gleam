import gleam/deque
import gleam/dict
import gleam/int
import gleam/list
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

const neighbours = [Top, Right, Bottom, Left]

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

      #(name, #(recursive, mundane))
    })
    |> dict.from_list

  let mundanes =
    dict.fold(parts, dict.new(), fn(acc, k, v) {
      dict.insert(acc, k, solve_mundane(v.1))
    })

  let recurses =
    int.range(0, 8, mundanes, fn(acc, _) {
      dict.fold(parts, dict.new(), fn(nacc, k, v) {
        dict.insert(nacc, k, solve_recursive(v.0, acc))
      })
    })
  let assert Ok(t) = dict.get(parts, "T")
  let assert Ok(e) =
    recurse_bfs(
      deque.from_list([[#(dir_to_pos(Left), Left, 0)]]),
      t.0,
      recurses,
      Right,
    )

  echo e.cost
  Ok(e.cost |> int.to_string)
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

fn solve_mundane(mundane: set.Set(Position)) -> SimplifiedRoom {
  let pairs = list.combination_pairs([Top, Right, Bottom, Left])

  list.map(pairs, fn(pair) {
    #(
      pair.0,
      mundane_bfs(deque.from_list([[dir_to_pos(pair.0)]]), mundane, pair.1),
    )
  })
  |> list.fold(dict.new(), fn(acc, re) {
    result.map(re.1, fn(e) {
      dict.insert(acc, re.0, [e, ..result.unwrap(dict.get(acc, re.0), [])])
    })
    |> result.unwrap(acc)
  })
  |> backfill
}

fn solve_recursive(
  recursed: dict.Dict(Position, String),
  mundanes: dict.Dict(String, SimplifiedRoom),
) -> SimplifiedRoom {
  let pairs = list.combination_pairs([Top, Right, Bottom, Left])
  list.map(pairs, fn(pair) {
    #(
      pair.0,
      recurse_bfs(
        deque.from_list([[#(dir_to_pos(pair.0), mirror(pair.0), 0)]]),
        recursed,
        mundanes,
        pair.1,
      ),
    )
  })
  |> list.fold(dict.new(), fn(acc, cur) {
    result.map(cur.1, fn(e) {
      dict.insert(acc, cur.0, [e, ..result.unwrap(dict.get(acc, cur.0), [])])
    })
    |> result.unwrap(acc)
  })
  |> backfill
}

fn mundane_bfs(
  q: deque.Deque(List(Position)),
  grid: set.Set(Position),
  end: Direction,
) {
  use #(p, q) <- result.try(deque.pop_front(q))
  use next <- result.try(list.first(p))

  case next == dir_to_pos(end) {
    True -> Ok(Edge(end, list.length(p) - 1))
    False ->
      neighbours
      |> list.map(move(next, _))
      |> list.filter(fn(x) { !list.contains(p, x) })
      |> list.filter(set.contains(grid, _))
      |> list.map(list.prepend(p, _))
      |> list.fold(q, deque.push_back)
      |> mundane_bfs(grid, end)
  }
}

fn recurse_bfs(
  q: deque.Deque(List(#(Position, Direction, Int))),
  recursed: dict.Dict(Position, String),
  mundanes: dict.Dict(String, SimplifiedRoom),
  end: Direction,
) {
  use #(p, q) <- result.try(deque.pop_front(q))
  use cur <- result.try(list.first(p))
  let epos = dir_to_pos(end)

  case cur.0 == dir_to_pos(end) {
    True ->
      dict.get(recursed, epos)
      |> result.try(dict.get(mundanes, _))
      |> result.try(dict.get(_, mirror(cur.1)))
      |> result.try(list.find(_, fn(e) { e.dir == end }))
      |> result.map(fn(e) { Edge(end, cur.2 + e.cost) })
      |> result.lazy_or(fn() { recurse_bfs(q, recursed, mundanes, end) })
    False -> {
      dict.get(recursed, cur.0)
      |> result.try(dict.get(mundanes, _))
      |> result.try(dict.get(_, mirror(cur.1)))
      |> result.unwrap([])
      |> list.filter(fn(e) {
        recursed
        |> dict.get(move(cur.0, e.dir))
        |> result.try(dict.get(mundanes, _))
        |> result.try(dict.get(_, mirror(e.dir)))
        |> result.is_ok
      })
      |> list.fold(q, fn(acc, e) {
        deque.push_back(acc, [
          #(move(cur.0, e.dir), e.dir, cur.2 + e.cost + 1),
          ..p
        ])
      })
      |> recurse_bfs(recursed, mundanes, end)
    }
  }
}

fn backfill(sr: SimplifiedRoom) -> SimplifiedRoom {
  dict.fold(sr, sr, fn(acc, k, vs) {
    list.fold(vs, acc, fn(acc, v) {
      let edges = dict.get(acc, v.dir) |> result.unwrap([])
      dict.insert(acc, v.dir, [Edge(k, v.cost), ..edges])
    })
  })
}

fn move(p: Position, d: Direction) {
  case d {
    Top -> Position(p.x, p.y - 1)
    Right -> Position(p.x + 1, p.y)
    Bottom -> Position(p.x, p.y + 1)
    Left -> Position(p.x - 1, p.y)
  }
}

fn dir_to_pos(d) {
  case d {
    Top -> Position(size / 2, 0)
    Right -> Position(size - 1, size / 2)
    Bottom -> Position(size / 2, size - 1)
    Left -> Position(0, size / 2)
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
