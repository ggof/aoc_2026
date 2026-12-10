import gleam/dict
import gleam/int
import gleam/list
import gleam/result
import gleam/string
import simplifile

type Instruction {
  At(x: Int, y: Int)
  From(from: String, dx: Int, dy: Int)
  Between(a: String, b: String)
}

pub fn execute() {
  let assert Ok(lines) = simplifile.read("input/07.txt")
  let lines = lines |> string.trim_end |> string.split("\n")
  let instructions = list.map(lines, parse_instruction)
  Ok([part1(instructions), part2(instructions)] |> string.join("\n"))
}

fn part1(instructions: List(#(String, Instruction))) {
  let instructions =
    list.group(instructions, fn(kv) { kv.0 })
    |> dict.map_values(fn(_, v) { list.map(v, fn(v) { v.1 }) })
    |> dict.to_list
  let solved = solve_all(dict.new(), instructions)
  let assert Ok(#(x, y)) = dict.get(solved, "SHOVEL")
  { int.to_string(x) <> "," <> int.to_string(y) } |> echo
}

// les ptits coquins; X est pas une destination direct. 
// On doit partir de X qui est un Between ou un From, 
// puis remonter la chaine "a l'envers" jusqu'a ce qu'on tombe 
// sur quelque chose de solved. Une fois qu'on a tout, on peut trouver X.
// Une autre option c'est peut etre de juste "truquer" le input;
// on pourrait remplacer les "Between" par 2 "From". Dans la liste de unsolved, 
// chaque key serait une liste d'instructions possible. Une fois qu'on a un At,
// on collapse et on ajoute a solved?
fn part2(instructions: List(#(String, Instruction))) {
  let instructions =
    list.group(instructions, fn(kv) { kv.0 })
    |> dict.map_values(fn(_, v) { list.map(v, fn(v) { v.1 }) })
    |> dict.to_list
  let solved = solve_all(dict.new(), instructions)
  let assert Ok(#(x, y)) = dict.get(solved, "X")
  { int.to_string(x) <> "," <> int.to_string(y) } |> echo
}

fn parse_instruction(line: String) {
  let parts = string.split(line, " ")
  case list.length(parts) {
    4 -> parse_at(parts)
    5 -> parse_from(parts)
    6 -> parse_between(parts)
    _ -> panic as { "line is not 4, 5 or 6 words: " <> line }
  }
}

fn parse_at(parts) {
  let assert [key, _, _, pos] = parts
  let assert [x, y] = string.split(pos, ",")
  let assert Ok(x) = int.parse(x)
  let assert Ok(y) = int.parse(y)
  #(key, At(x, y))
}

fn parse_from(parts) {
  let assert [key, _, dst, _, other] = parts
  let assert [x, y] = string.split(dst, ",")
  let assert Ok(dx) = int.parse(string.remove_prefix(x, "+"))
  let assert Ok(dy) = int.parse(string.remove_prefix(y, "+"))
  #(key, From(other, dx, dy))
}

fn parse_between(parts) {
  let assert [key, _, _, a, _, b] = parts
  #(key, Between(a, b))
}

fn solve_all(
  solved: dict.Dict(String, #(Int, Int)),
  remaining: List(#(String, List(Instruction))),
) {
  let #(solvable, unsolvable) =
    list.partition(remaining, can_be_solved(solved, _))

  case solvable, unsolvable {
    _, [] -> solved
    [], _ -> solved
    _, _ -> list.fold(solvable, solved, solve) |> solve_all(unsolvable)
  }
}

fn can_be_solved(graph, val: #(String, List(Instruction))) {
  list.any(val.1, fn(instr) {
    case instr {
      At(_, _) -> True
      Between(a, b) ->
        [dict.get(graph, a), dict.get(graph, b)] |> result.all() |> result.is_ok
      From(a, _, _) -> result.is_ok(dict.get(graph, a))
    }
  })
}

fn solve(solved, cur: #(String, List(Instruction))) {
  let res =
    list.map(cur.1, simplify_if_possible(solved, _))
    |> list.find(fn(cur) {
      case cur {
        At(_, _) -> True
        _ -> False
      }
    })

  case res {
    Ok(At(x, y)) -> dict.insert(solved, cur.0, #(x, y))
    _ ->
      panic as {
        cur.0
        <> " cannot be simplified from equations: ["
        <> { list.map(cur.1, to_string) |> string.join(",") }
        <> "]"
      }
  }
}

fn simplify_if_possible(solved, val) {
  case val {
    From(from, dx, dy) -> {
      case dict.get(solved, from) {
        Ok(#(x, y)) -> At(x + dx, y + dy)
        _ -> val
      }
    }
    Between(a, b) -> {
      case dict.get(solved, a), dict.get(solved, b) {
        Ok(#(xa, ya)), Ok(#(xb, yb)) -> At({ xa + xb } / 2, { ya + yb } / 2)
        _, _ -> val
      }
    }
    _ -> val
  }
}

fn to_string(i: Instruction) {
  case i {
    At(x:, y:) -> "At(" <> int.to_string(x) <> ", " <> int.to_string(y) <> ")"
    From(from:, dx:, dy:) ->
      "From("
      <> from
      <> ", "
      <> int.to_string(dx)
      <> ", "
      <> int.to_string(dy)
      <> ")"
    Between(a:, b:) -> "Between(" <> a <> ", " <> b <> ")"
  }
}
