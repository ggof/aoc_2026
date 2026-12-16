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

type Blueprint =
  dict.Dict(Position, String)

type Tile =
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
      let assert [name, blueprint, mundane] = string.split(str, "\n\n")
      let name = string.slice(name, 6, 1)
      let mundane =
        mundane
        |> string.split("\n")
        |> list.map(string.to_graphemes)
        |> build_mundane()

      let bluprint =
        blueprint
        |> string.split("\n")
        |> list.map(string.to_graphemes)
        |> build_blueprint()

      #(name, #(bluprint, mundane))
    })
    |> dict.from_list

  let mundanes =
    dict.fold(parts, dict.new(), fn(acc, k, v) {
      dict.insert(acc, k, solve_mundane(v.1))
    })

  let tiles =
    int.range(0, 8, mundanes, fn(acc, _) {
      dict.fold(parts, dict.new(), fn(nacc, k, v) {
        dict.insert(nacc, k, solve_recursive(v.0, acc))
      })
    })

  let assert Ok(t) = dict.get(parts, "T")

  deque.from_list([[State(dir_to_pos(Left), mirror(Left), 0)]])
  |> recurse_bfs(t.0, tiles, Right)
  |> result.map(fn(e) { int.to_string(e.cost) })
  |> result.replace_error("no path possible")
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

fn build_blueprint(grid: List(List(String))) -> Blueprint {
  list.index_fold(grid, dict.new(), fn(acc, cur, y) {
    list.index_fold(cur, acc, fn(acc, cur, x) {
      dict.insert(acc, Position(x, y), cur)
    })
  })
}

fn solve_mundane(mundane: set.Set(Position)) -> Tile {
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
  mundanes: dict.Dict(String, Tile),
) -> Tile {
  list.combination_pairs([Top, Right, Bottom, Left])
  |> list.map(fn(pair) {
    let q = deque.from_list([[State(dir_to_pos(pair.0), mirror(pair.0), 0)]])
    #(pair.0, recurse_bfs(q, recursed, mundanes, pair.1))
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
  let assert Ok(cur) = list.first(p)

  case cur == dir_to_pos(end) {
    True -> Ok(Edge(end, list.length(p) - 1))
    False ->
      neighbours
      |> list.map(move(cur, _))
      |> list.filter(fn(x) { !list.contains(p, x) })
      |> list.filter(set.contains(grid, _))
      |> list.map(list.prepend(p, _))
      |> list.fold(q, deque.push_back)
      |> mundane_bfs(grid, end)
  }
}

type State {
  State(pos: Position, dir: Direction, cost: Int)
}

fn recurse_bfs(
  q: deque.Deque(List(State)),
  blueprint: dict.Dict(Position, String),
  tiles: dict.Dict(String, Tile),
  end: Direction,
) {
  use #(p, q) <- result.try(deque.pop_front(q))
  let assert Ok(cur) = list.first(p)
  let end_pos = dir_to_pos(end)

  case cur.pos == end_pos {
    True ->
      get_tile(blueprint, tiles, end_pos, cur.dir)
      |> result.try(list.find(_, fn(e) { e.dir == end }))
      |> result.map(fn(e) { Edge(end, cur.cost + e.cost) })
      |> result.lazy_or(fn() { recurse_bfs(q, blueprint, tiles, end) })
    False ->
      get_tile(blueprint, tiles, cur.pos, cur.dir)
      |> result.unwrap([])
      |> list.filter(is_in(blueprint, tiles, cur, _))
      |> list.fold(q, fn(acc, e) {
        let nxt = State(move(cur.pos, e.dir), e.dir, cur.cost + e.cost + 1)
        deque.push_back(acc, [nxt, ..p])
      })
      |> recurse_bfs(blueprint, tiles, end)
  }
}

fn is_in(blueprint, tiles, cur: State, e: Edge) {
  get_tile(blueprint, tiles, move(cur.pos, e.dir), e.dir) |> result.is_ok
}

fn get_tile(blueprint: Blueprint, tiles: dict.Dict(String, Tile), pos, dir) {
  use name <- result.try(dict.get(blueprint, pos))
  use tiles <- result.try(dict.get(tiles, name))
  dict.get(tiles, mirror(dir))
}

fn backfill(tile: Tile) -> Tile {
  dict.fold(tile, tile, fn(acc, k, vs) {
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

fn dir_to_pos(d: Direction) {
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
