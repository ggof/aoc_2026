import argv
import day01
import gleam/io

fn parse_args(args: List(string), then: fn(string) -> Result(String, String)) -> Result(String, String) {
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
      _ -> Error("not implemented")
    }
  }

  case result {
    Ok(value) -> io.println(value)
    Error(value) -> io.println_error("failed to run: " <> value)
  }
}
