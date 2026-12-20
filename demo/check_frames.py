"""Check the snapshots emitted by snake_tb for the bundled program."""
from pathlib import Path
import sys


def read_frames(path):
    lines = iter(Path(path).read_text().splitlines())
    frames = []
    for line in lines:
        if line == "DONE":
            break
        if line.startswith("FRAME "):
            if line != f"FRAME {len(frames)}":
                raise ValueError("Out-of-order frame")
            tiles = [next(lines, "") for _ in range(512)]
            if set(tiles) - set("0123") or tiles.count("3") != 1:
                raise ValueError(f"Invalid capture in {line}")
            frames.append(bytes(map(int, tiles)))
    else:
        raise ValueError("Missing DONE marker")
    if len(frames) != 32 or len({f.index(3) for f in frames}) < 2:
        raise ValueError("Expected 32 snapshots with a moving head")
    return frames


if __name__ == "__main__":
    frames = read_frames(sys.argv[1])
    print(f"PASS Snake: {len(frames)} captures, {len(set(frames))} distinct grids")
