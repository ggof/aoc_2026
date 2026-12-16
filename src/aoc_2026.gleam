import day04
import day12
import day11
import day10
import day09
import day08
import day07
import day06
import day05
import day03
import argv
import day01
import day02
import gleam/io

fn parse_args(
  args: List(string),
  then: fn(string) -> Result(String, String),
) -> Result(String, String) {
  case args {
    [day] -> then(day)
    _ -> Error("this program requires exactly 1 argument")
  }
}

pub fn main() -> Nil {
  let args = argv.load()
  let result = {
    use day <- parse_args(args.arguments)
    case day {
      "01" -> day01.execute()
      "02" -> day02.execute()
      "03" -> day03.execute()
      "04" -> day04.execute()
      "05" -> day05.execute()
      "06" -> day06.execute()
      "07" -> day07.execute()
      "08" -> day08.execute()
      "09" -> day09.execute()
      "10" -> day10.execute()
      "11" -> day11.execute()
      "12" -> day12.execute()
      _ -> Error("not implemented")
    }
  }

  case result {
    Ok(value) -> io.println(value)
    Error(value) -> io.println_error("failed to run: " <> value)
  }
}
