import gleam/int
import gleam/list
import gleam/option
import gleam/string
import simplifile

type Condition {
  GT(nb: Int)
  LT(nb: Int)
}

type Instruction {
  AddToAcc(value: Int, condition: option.Option(Condition))
  SubAccFrom(value: Int, condition: option.Option(Condition))
}

pub fn execute() {
  let assert Ok(input) = simplifile.read("input/11.txt")
  let instructions =
    input
    |> string.trim_end
    |> string.split("\n")
    |> list.map(parse_instruction)

  [part1, part2]
  |> list.map(fn(f) { f(instructions) })
  |> list.map(int.to_string)
  |> string.join("\n")
  |> Ok
}

fn parse_instruction(line: String) {
  case string.split(line, " ") {
    [_, _, "acc", _, nb] -> AddToAcc(must(int.parse(nb)), option.None)
    [_, _, "acc", _, nb, _, _, ">", cnd] ->
      AddToAcc(must(int.parse(nb)), option.Some(GT(must(int.parse(cnd)))))
    [_, _, "acc", _, nb, _, _, "<", cnd] ->
      AddToAcc(must(int.parse(nb)), option.Some(LT(must(int.parse(cnd)))))

    [_, _, nb, _, "acc"] -> SubAccFrom(must(int.parse(nb)), option.None)
    [_, _, nb, _, "acc", _, _, ">", cnd] ->
      SubAccFrom(must(int.parse(nb)), option.Some(GT(must(int.parse(cnd)))))
    [_, _, nb, _, "acc", _, _, "<", cnd] ->
      SubAccFrom(must(int.parse(nb)), option.Some(LT(must(int.parse(cnd)))))
    _ -> panic as { "not a valid line format: " <> line }
  }
}

fn part1(instructions) {
  list.fold(instructions, 2026, apply_instruction)
}

fn apply_instruction(acc, inst) {
  case inst {
    AddToAcc(nb, option.None) -> acc + nb
    AddToAcc(nb, option.Some(GT(c))) if acc > c -> acc + nb
    AddToAcc(nb, option.Some(LT(c))) if acc < c -> acc + nb
    SubAccFrom(nb, option.None) -> nb - acc
    SubAccFrom(nb, option.Some(GT(c))) if acc > c -> nb - acc
    SubAccFrom(nb, option.Some(LT(c))) if acc < c -> nb - acc
    _ -> acc
  }
}

fn must(a) {
  let assert Ok(a) = a
  a
}

// AI GENERATED CODE
type Interval {
  Interval(lower: Int, upper: Int)
}

fn part2(instructions: List(Instruction)) -> Int {
  instructions
  |> list.reverse
  |> list.fold([Interval(2026, 2026)], reverse_instruction)
  |> list.fold(0, fn(total, interval) {
    total + interval.upper - interval.lower + 1
  })
}

fn reverse_instruction(
  intervals: List(Interval),
  instruction: Instruction,
) -> List(Interval) {
  intervals
  |> list.flat_map(predecessors(_, instruction))
  |> normalize_intervals
}

fn predecessors(output: Interval, instruction: Instruction) -> List(Interval) {
  case instruction {
    AddToAcc(value, option.None) -> [
      Interval(output.lower - value, output.upper - value),
    ]
    SubAccFrom(value, option.None) -> [reflect(output, value)]

    AddToAcc(value, option.Some(condition)) -> {
      let executed = Interval(output.lower - value, output.upper - value)
      list.append(
        filter_interval(executed, condition, True),
        filter_interval(output, condition, False),
      )
    }
    SubAccFrom(value, option.Some(condition)) ->
      list.append(
        filter_interval(reflect(output, value), condition, True),
        filter_interval(output, condition, False),
      )
  }
}

fn reflect(interval: Interval, value: Int) -> Interval {
  Interval(value - interval.upper, value - interval.lower)
}

fn filter_interval(
  interval: Interval,
  condition: Condition,
  executed: Bool,
) -> List(Interval) {
  let filtered = case condition, executed {
    GT(limit), True ->
      Interval(int.max(interval.lower, limit + 1), interval.upper)
    GT(limit), False -> Interval(interval.lower, int.min(interval.upper, limit))
    LT(limit), True ->
      Interval(interval.lower, int.min(interval.upper, limit - 1))
    LT(limit), False -> Interval(int.max(interval.lower, limit), interval.upper)
  }

  case filtered.lower <= filtered.upper {
    True -> [filtered]
    False -> []
  }
}

fn normalize_intervals(intervals: List(Interval)) -> List(Interval) {
  let sorted =
    list.sort(intervals, fn(left, right) {
      int.compare(left.lower, right.lower)
    })

  case sorted {
    [] -> []
    [first, ..rest] ->
      rest
      |> list.fold([first], merge_interval)
      |> list.reverse
  }
}

fn merge_interval(reversed: List(Interval), next: Interval) -> List(Interval) {
  case reversed {
    [current, ..rest] if next.lower <= current.upper + 1 -> [
      Interval(current.lower, int.max(current.upper, next.upper)),
      ..rest
    ]
    _ -> [next, ..reversed]
  }
}
