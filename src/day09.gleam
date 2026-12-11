import gleam/dict
import gleam/list
import gleam/string
import simplifile

type Connection {
  Damaged
  Trace(t: Bool, r: Bool, b: Bool, l: Bool)
}

const blocked = Trace(False, False, False, False)

const horizontal = Trace(False, True, False, True)

const vertical = Trace(True, False, True, False)

const top_left = Trace(False, True, True, False)

const top_right = Trace(False, False, True, True)

const btm_left = Trace(True, True, False, False)

const btm_right = Trace(True, False, False, True)

type Position {
  Position(x: Int, y: Int)
}

pub fn execute() {
  // TODO: build the grid
  let assert Ok(input) = simplifile.read("input/09.txt")
  let grid = input |> string.split("\n") |> list.map(string.to_graphemes)
  let grid = list.index_fold(grid, dict.new(), to_grid)
  // TODO: keys to list
  let keys = dict.keys(grid)
  // TODO: recursive_check(grid, keys)
  let grid = recursive_check(grid, keys)
  // TODO: value filter_value(grid, trace)
  echo grid
  // TODO: calculate total
  echo calculate_total(grid)
  Ok("")
}

fn calculate_total(grid: dict.Dict(Position, Connection)) {
  dict.filter(grid, fn(_, v) {
    case v {
      Trace(False, False, False, False) -> False
      Damaged -> False
      _ -> True
    }
  })
  |> dict.fold(0, fn(acc, k, v) {
    case v {
      // vertical
      Trace(True, False, True, False) -> 2
      // horizontal
      Trace(False, True, False, True) -> 3
      // F
      Trace(False, True, True, False) -> 5
      // 7
      Trace(False, False, True, True) -> 7
      // L
      Trace(True, True, False, False) -> 11
      // J
      Trace(True, False, False, True) -> 13
      _ -> 0
    }
    * { 1 + k.x * 1000 + k.y }
    + acc
  })
}

fn to_grid(grid: dict.Dict(Position, Connection), lst: List(String), y: Int) {
  list.index_fold(lst, grid, fn(acc, cur, x) {
    to_grid_position(y, acc, cur, x)
  })
}

fn to_grid_position(
  y: Int,
  grid: dict.Dict(Position, Connection),
  itm: String,
  x: Int,
) {
  let val = case itm {
    "#" -> blocked
    "." -> Damaged
    "|" -> vertical
    "-" -> horizontal
    "F" -> top_left
    "L" -> btm_left
    "7" -> top_right
    "J" -> btm_right
    _ -> panic as { "not a valid char: " <> itm }
  }

  dict.insert(grid, Position(x, y), val)
}

fn recursive_check(grid: dict.Dict(Position, Connection), q: List(Position)) {
  let assert [pos, ..q] = q

  let assert Ok(cur) = dict.get(grid, pos)
  let next = case cur {
    Damaged -> try_deduce(grid, cur, pos)
    _ -> cur
  }

  let #(grid, q) = case cur == next {
    True -> #(grid, q)
    // did not change
    False -> {
      let grid = dict.insert(grid, pos, next)
      let q =
        [
          Position(pos.x, pos.y - 1),
          Position(pos.x + 1, pos.y),
          Position(pos.x, pos.y + 1),
          Position(pos.x - 1, pos.y),
        ]
        |> list.filter(fn(pos) {
          case dict.get(grid, pos) {
            Ok(Damaged) -> True
            _ -> False
          }
        })
        |> list.append(q, _)
      #(grid, q)
    }
  }

  case q {
    [] -> grid
    _ -> recursive_check(grid, q)
  }
}

fn try_deduce(
  grid: dict.Dict(Position, Connection),
  cur: Connection,
  pos: Position,
) {
  // get surroundings
  // top, right, bottom, left
  let surroundings =
    [
      Position(pos.x, pos.y - 1),
      Position(pos.x + 1, pos.y),
      Position(pos.x, pos.y + 1),
      Position(pos.x - 1, pos.y),
    ]
    |> list.map(dict.get(grid, _))

  case surroundings {
    // what can lead to a TopLeftCorner?
    // top and left are walls
    [Error(_), Ok(_), Ok(_), Error(_)] -> top_left
    // bottom and right connect
    [_, Ok(Trace(_, _, _, True)), Ok(Trace(True, _, _, _)), _] -> top_left
    // top cannot connect and left is wall
    [Ok(Trace(_, _, False, _)), Ok(_), Ok(_), Error(_)] -> top_left
    // top is wall and left cannot connect
    [Error(_), Ok(_), Ok(_), Ok(Trace(_, False, _, _))] -> top_left
    // left and top cannot connect
    [Ok(Trace(_, _, False, _)), Ok(_), Ok(_), Ok(Trace(_, False, _, _))] ->
      top_left

    // what can lead to a TopRightCorner?
    // top and right are walls
    [Error(_), Error(_), Ok(_), Ok(_)] -> top_right
    // bottom and left connect
    [_, _, Ok(Trace(True, _, _, _)), Ok(Trace(_, True, _, _))] -> top_right
    // top is wall and right cannot connect
    [Error(_), Ok(Trace(_, _, _, False)), Ok(_), Ok(_)] -> top_right
    // top cannot connect and right is wall
    [Ok(Trace(_, _, False, _)), Error(_), Ok(_), Ok(_)] -> top_right
    // top and right cannot connect
    [Ok(Trace(_, _, False, _)), Ok(Trace(_, _, _, False)), Ok(_), Ok(_)] ->
      top_right

    // what can lead to a BtmLeftCorner?
    // btm and left are walls
    [Ok(_), Ok(_), Error(_), Error(_)] -> btm_left
    // top and right connect
    [Ok(Trace(_, _, True, _)), Ok(Trace(_, _, _, True)), _, _] -> btm_left
    // btm cannot connect and left is wall
    [Ok(_), Ok(_), Ok(Trace(False, _, _, _)), Error(_)] -> btm_left
    // btm is wall and left cannot connect
    [Ok(_), Ok(_), Error(_), Ok(Trace(_, False, _, _))] -> btm_left
    // btm and left cannot connect
    [Ok(_), Ok(_), Ok(Trace(False, _, _, _)), Ok(Trace(_, False, _, _))] ->
      btm_left

    // what can lead to a BtmRightCorner?
    // btm and right are walls
    [Ok(_), Error(_), Error(_), Ok(_)] -> btm_right
    // top and left connect
    [Ok(Trace(_, _, True, _)), _, _, Ok(Trace(_, True, _, _))] -> btm_right
    // btm cannot connect and right is wall
    [Ok(_), Error(_), Ok(Trace(False, _, _, _)), Ok(_)] -> btm_right
    // btm is wall and right cannot connect
    [Ok(_), Ok(Trace(_, _, _, False)), Error(_), Ok(_)] -> btm_right
    // btm and right cannot connect
    [Ok(_), Ok(Trace(_, _, _, False)), Ok(Trace(False, _, _, _)), Ok(_)] ->
      btm_right

    // what can lead to a Vertical?
    // top and bottom can connect
    [Ok(Trace(_, _, True, _)), _, Ok(Trace(True, _, _, _)), _] -> vertical
    // left is wall and right cannot connect
    [Ok(_), Ok(Trace(_, _, _, False)), Ok(_), Error(_)] -> vertical
    // left cannot connect and right is wall
    [Ok(_), Error(_), Ok(_), Ok(Trace(_, False, _, _))] -> vertical
    // left and right cannot connect
    [Ok(_), Ok(Trace(_, _, _, False)), Ok(_), Ok(Trace(_, False, _, _))] ->
      vertical
    // what can lead to a Horizontal?
    // left and right can connect
    [_, Ok(Trace(_, _, _, True)), _, Ok(Trace(_, True, _, _))] -> horizontal
    // top is wall and btm cannot connect
    [Error(_), Ok(_), Ok(Trace(False, _, _, _)), Ok(_)] -> horizontal
    // top cannot connect and btm is wall
    [Ok(Trace(_, _, False, _)), Ok(_), Error(_), Ok(_)] -> horizontal
    // top and btm cannot connect
    [Ok(Trace(_, _, False, _)), Ok(_), Ok(Trace(False, _, _, _)), Ok(_)] ->
      horizontal

    // cannot deduce anything; return the same connection
    _ -> cur
  }
}
