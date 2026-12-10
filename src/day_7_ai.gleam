import gleam/dict
import gleam/int
import gleam/io
import gleam/list
import gleam/result
import gleam/string
import simplifile

type Instruction {
  At(x: Int, y: Int)
  From(from: String, dx: Int, dy: Int)
  Between(a: String, b: String)
}

// Exact arithmetic avoids rounding errors from the Between equations.
type Rational {
  Rational(numerator: Int, denominator: Int)
}

type Vector {
  Vector(x: Rational, y: Rational)
}

type Row {
  Row(coefficients: dict.Dict(Int, Rational), rhs: Vector)
}

pub fn main() {
  case execute() {
    Ok(answer) -> io.println(answer)
    Error(error) -> io.println_error(error)
  }
}

pub fn execute() {
  let assert Ok(lines) = simplifile.read("input/07.txt")
  let instructions =
    lines
    |> string.trim_end
    |> string.split("\n")
    |> list.map(parse_instruction)

  let names =
    instructions
    |> list.flat_map(instruction_names)
    |> list.unique

  let variable_indices =
    names
    |> list.index_map(fn(name, index) { #(name, index) })
    |> dict.from_list

  let rows = list.map(instructions, instruction_to_row(_, variable_indices))

  let solved = gaussian_elimination(rows, list.length(names), 0, [])

  let assert Ok(x_index) = dict.get(variable_indices, "X")
  let assert Ok(Vector(x, y)) = find_unique_solution(solved, x_index)

  Ok(rational_to_int_string(x) <> "," <> rational_to_int_string(y))
}

fn parse_instruction(line: String) -> #(String, Instruction) {
  let parts = string.split(line, " ")

  case parts {
    [key, "is", "at", position] -> {
      let assert [x, y] = string.split(position, ",")
      let assert Ok(x) = int.parse(x)
      let assert Ok(y) = int.parse(y)
      #(key, At(x, y))
    }
    [key, "is", displacement, "from", source] -> {
      let assert [dx, dy] = string.split(displacement, ",")
      let assert Ok(dx) = int.parse(string.remove_prefix(dx, "+"))
      let assert Ok(dy) = int.parse(string.remove_prefix(dy, "+"))
      #(key, From(source, dx, dy))
    }
    [key, "is", "between", a, "and", b] -> #(key, Between(a, b))
    _ -> panic as { "Invalid instruction: " <> line }
  }
}

fn instruction_names(instruction: #(String, Instruction)) -> List(String) {
  case instruction.1 {
    At(_, _) -> [instruction.0]
    From(source, _, _) -> [instruction.0, source]
    Between(a, b) -> [instruction.0, a, b]
  }
}

fn instruction_to_row(
  instruction: #(String, Instruction),
  variable_indices: dict.Dict(String, Int),
) -> Row {
  case instruction {
    #(key, At(x, y)) -> {
      let coefficients =
        [#(variable(variable_indices, key), rational(1, 1))]
        |> coefficients_from_list

      Row(coefficients, Vector(rational(x, 1), rational(y, 1)))
    }
    #(key, From(source, dx, dy)) -> {
      let coefficients =
        [
          #(variable(variable_indices, key), rational(1, 1)),
          #(variable(variable_indices, source), rational(-1, 1)),
        ]
        |> coefficients_from_list

      Row(coefficients, Vector(rational(dx, 1), rational(dy, 1)))
    }
    #(key, Between(a, b)) -> {
      let coefficients =
        [
          #(variable(variable_indices, key), rational(2, 1)),
          #(variable(variable_indices, a), rational(-1, 1)),
          #(variable(variable_indices, b), rational(-1, 1)),
        ]
        |> coefficients_from_list

      Row(coefficients, Vector(rational(0, 1), rational(0, 1)))
    }
  }
}

fn variable(variable_indices: dict.Dict(String, Int), name: String) -> Int {
  let assert Ok(index) = dict.get(variable_indices, name)
  index
}

fn coefficients_from_list(
  coefficients: List(#(Int, Rational)),
) -> dict.Dict(Int, Rational) {
  list.fold(coefficients, dict.new(), fn(result, coef) {
    add_coefficient(result, coef.0, coef.1)
  })
}

fn add_coefficient(
  coefficients: dict.Dict(Int, Rational),
  index: Int,
  value: Rational,
) -> dict.Dict(Int, Rational) {
  let value =
    dict.get(coefficients, index)
    |> result.unwrap(rational(0, 1))
    |> rational_add(value)

  case value.numerator {
    0 -> dict.delete(coefficients, index)
    _ -> dict.insert(coefficients, index, value)
  }
}

// Reduced row-echelon elimination. Each pivot is eliminated from both the
// remaining rows and the previously selected pivot rows.
fn gaussian_elimination(
  rows: List(Row),
  variable_count: Int,
  column: Int,
  pivots: List(Row),
) -> List(Row) {
  case column == variable_count {
    True -> pivots
    False ->
      case take_pivot(rows, column) {
        Error(_) ->
          gaussian_elimination(rows, variable_count, column + 1, pivots)
        Ok(#(pivot, remaining)) -> {
          let pivot = normalize_pivot(pivot, column)
          let pivots = eliminate_from_rows(pivots, column, pivot)
          let remaining = eliminate_from_rows(remaining, column, pivot)
          gaussian_elimination(remaining, variable_count, column + 1, [
            pivot,
            ..pivots
          ])
        }
      }
  }
}

fn take_pivot(rows: List(Row), column: Int) -> Result(#(Row, List(Row)), Nil) {
  case rows {
    [] -> Error(Nil)
    [row, ..rest] ->
      case dict.get(row.coefficients, column) {
        Ok(_) -> Ok(#(row, rest))
        Error(_) ->
          case take_pivot(rest, column) {
            Ok(#(pivot, remaining)) -> Ok(#(pivot, [row, ..remaining]))
            Error(_) -> Error(Nil)
          }
      }
  }
}

fn normalize_pivot(row: Row, column: Int) -> Row {
  let assert Ok(pivot) = dict.get(row.coefficients, column)
  scale_row(row, rational_divide(rational(1, 1), pivot))
}

fn eliminate_from_rows(rows: List(Row), column: Int, pivot: Row) -> List(Row) {
  list.map(rows, eliminate_from_row(_, column, pivot))
}

fn eliminate_from_row(row: Row, column: Int, pivot: Row) -> Row {
  case dict.get(row.coefficients, column) {
    Error(_) -> row
    Ok(factor) -> {
      let coefficients =
        dict.fold(
          pivot.coefficients,
          row.coefficients,
          fn(result, index, value) {
            add_coefficient(
              result,
              index,
              rational_multiply(value, factor) |> rational_negate,
            )
          },
        )

      Row(
        coefficients,
        vector_subtract(row.rhs, vector_scale(pivot.rhs, factor)),
      )
    }
  }
}

fn scale_row(row: Row, factor: Rational) -> Row {
  Row(
    dict.map_values(row.coefficients, fn(_, value) {
      rational_multiply(value, factor)
    }),
    vector_scale(row.rhs, factor),
  )
}

// In reduced row-echelon form, a uniquely determined variable has a row with
// no free variables left in it.
fn find_unique_solution(
  rows: List(Row),
  variable_index: Int,
) -> Result(Vector, Nil) {
  list.find_map(rows, fn(row) {
    case dict.to_list(row.coefficients) {
      [#(index, _)] if index == variable_index -> Ok(row.rhs)
      _ -> Error(Nil)
    }
  })
}

fn vector_scale(vector: Vector, factor: Rational) -> Vector {
  Vector(
    rational_multiply(vector.x, factor),
    rational_multiply(vector.y, factor),
  )
}

fn vector_subtract(a: Vector, b: Vector) -> Vector {
  Vector(rational_subtract(a.x, b.x), rational_subtract(a.y, b.y))
}

fn rational(numerator: Int, denominator: Int) -> Rational {
  let #(numerator, denominator) = case denominator < 0 {
    True -> #(-numerator, -denominator)
    False -> #(numerator, denominator)
  }
  let divisor = gcd(int.absolute_value(numerator), denominator)
  Rational(numerator / divisor, denominator / divisor)
}

fn rational_add(a: Rational, b: Rational) -> Rational {
  rational(
    a.numerator * b.denominator + b.numerator * a.denominator,
    a.denominator * b.denominator,
  )
}

fn rational_subtract(a: Rational, b: Rational) -> Rational {
  rational_add(a, rational_negate(b))
}

fn rational_negate(value: Rational) -> Rational {
  rational(-value.numerator, value.denominator)
}

fn rational_multiply(a: Rational, b: Rational) -> Rational {
  rational(a.numerator * b.numerator, a.denominator * b.denominator)
}

fn rational_divide(a: Rational, b: Rational) -> Rational {
  rational(a.numerator * b.denominator, a.denominator * b.numerator)
}

fn rational_to_int_string(value: Rational) -> String {
  let assert 0 = value.numerator % value.denominator
  int.to_string(value.numerator / value.denominator)
}

fn gcd(a: Int, b: Int) -> Int {
  case b {
    0 -> a
    _ -> gcd(b, a % b)
  }
}
