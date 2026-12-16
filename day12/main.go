package main

import (
	"fmt"
	"maps"
	"os"
	"slices"
	"strings"
	"time"
)

const size = 19

type direction int

const (
	directionUp direction = iota
	directionRight
	directionDown
	directionLeft
)

var pairs = [][]direction{
	{directionUp, directionRight},
	{directionUp, directionDown},
	{directionUp, directionLeft},
	{directionRight, directionDown},
	{directionRight, directionLeft},
	{directionDown, directionLeft},
}

type set[T comparable] = map[T]struct{}

type simplifiedRoom = map[direction][]edge

type position struct{ x, y int }

type edge struct {
	direction direction
	cost      int
}

type room struct {
	recurse map[position]rune
	mundane map[position]struct{}
}

func main() {
	start := time.Now()
	input, err := os.ReadFile("input/12.txt")
	if err != nil {
		panic(err)
	}

	rooms := parse(string(input))

	mundanes := make(map[rune]simplifiedRoom)
	for name, r := range rooms {
		mundanes[name] = solveMundane(r.mundane)
	}

	acc := mundanes
	for range 8 {
		tmp := make(map[rune]simplifiedRoom)
		for name, r := range rooms {
			tmp[name] = solveRecurse(r.recurse, acc)
		}

		acc = tmp
	}

	e, _ := recurseBFS(rooms['T'].recurse, acc, directionLeft, directionRight)
	fmt.Println(e.cost, "in", time.Since(start))
}

func parse(input string) map[rune]room {
	rooms := make(map[rune]room)
	for roomString := range strings.SplitSeq(input, "\n\n\n") {
		recurse := make(map[position]rune)
		mundane := make(set[position])

		parts := strings.Split(roomString, "\n\n")

		// recurse
		for y, row := range strings.Split(parts[1], "\n") {
			for x, c := range row {
				recurse[position{x, y}] = c
			}
		}

		// mundane
		for y, row := range strings.Split(parts[2], "\n") {
			for x, c := range row {
				if c == '.' {
					mundane[position{x, y}] = struct{}{}
				}
			}
		}

		rooms[rune(parts[0][6])] = room{recurse, mundane}
	}

	return rooms
}

func solveMundane(mundane set[position]) simplifiedRoom {
	edgesByDir := make(simplifiedRoom)
	for _, pair := range pairs {
		if e, ok := mundaneBFS(mundane, pair[0], pair[1]); ok {
			edgesByDir[pair[0]] = append(edgesByDir[pair[0]], e)
		}
	}

	return backfill(edgesByDir)
}

func mundaneBFS(mundane set[position], beg, end direction) (edge, bool) {
	q := [][]position{{beg.position()}}
	epos := end.position()

	for len(q) > 0 {
		next := q[0]
		q = q[1:]
		p := next[len(next)-1]

		if p == epos {
			return edge{end, len(next) - 1}, true
		}

		neighbours := []position{p.move(directionUp), p.move(directionRight), p.move(directionDown), p.move(directionLeft)}
		for _, n := range neighbours {
			if slices.Contains(next, n) {
				continue
			}
			if _, ok := mundane[n]; ok {
				q = append(q, append(append([]position(nil), next...), n))
			}
		}
	}

	// no paths from this edge
	return edge{}, false
}

// needed to make sure you can go from left to right when you have a right to left connection
func backfill(sr simplifiedRoom) simplifiedRoom {
	m2 := make(simplifiedRoom)
	maps.Copy(m2, sr)

	for k, vs := range m2 {
		for _, v := range vs {
			sr[v.direction] = append(sr[v.direction], edge{k, v.cost})
		}
	}

	return sr
}

func solveRecurse(recurse map[position]rune, mundanes map[rune]simplifiedRoom) simplifiedRoom {
	edgesByDir := make(simplifiedRoom)
	for _, pair := range pairs {
		if e, ok := recurseBFS(recurse, mundanes, pair[0], pair[1]); ok {
			edgesByDir[pair[0]] = append(edgesByDir[pair[0]], e)
		}
	}

	return backfill(edgesByDir)
}

type state struct {
	position  position
	direction direction
	cost      int
}

func recurseBFS(recurse map[position]rune, mundanes map[rune]simplifiedRoom, beg, end direction) (edge, bool) {
	q := [][]state{{{beg.position(), beg.mirrored(), 0}}}
	epos := end.position()

	for len(q) > 0 {
		next := q[0]
		q = q[1:]
		cur := next[len(next)-1]

		if cur.position == epos {
			for _, e := range mundanes[recurse[epos]][cur.direction.mirrored()] {
				if e.direction == end {
					return edge{end, cur.cost + e.cost}, true
				}
			}

			// we got to the end position, but cannot enter from here; that is basically a dead-end
			continue
		}

		// edges are the only possible outcomes from here
		for _, e := range mundanes[recurse[cur.position]][cur.direction.mirrored()] {
			nxt := cur.position.move(e.direction)
			// if the other room connects somewhere from where we enter
			if _, ok := mundanes[recurse[nxt]][e.direction.mirrored()]; ok {
				q = append(q, append(append([]state(nil), next...), state{nxt, e.direction, cur.cost + e.cost + 1}))
			}
		}
	}

	// no paths from this edge
	return edge{}, false
}

func (d direction) mirrored() direction {
	return ((d + 2) % 4)
}

func (d direction) position() position {
	switch d {
	case directionUp:
		return position{size / 2, 0}
	case directionDown:
		return position{size / 2, size - 1}
	case directionLeft:
		return position{0, size / 2}
	case directionRight:
		return position{size - 1, size / 2}
	default:
		panic("not a valid direction")
	}
}

func (p position) move(d direction) position {
	switch d {
	case directionUp:
		return position{p.x, p.y - 1}
	case directionDown:
		return position{p.x, p.y + 1}
	case directionLeft:
		return position{p.x - 1, p.y}
	case directionRight:
		return position{p.x + 1, p.y}
	default:
		panic("not a valid direction")
	}
}
