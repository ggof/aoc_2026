pub type Position {
  Position(x: Int, y: Int)
}

pub fn difference(p1: Position, p2: Position) {
  Position(p1.x - p2.x, p1.y - p2.y)
}

pub fn sum(p1: Position, p2: Position) {
  Position(p1.x + p2.x, p1.y + p2.y)
}
