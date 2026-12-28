#!/usr/bin/env python3
"""Run every query in ev_adoption_queries.sql and print the results."""
import math
import re
import sqlite3
from pathlib import Path

SQL_FILE = Path(__file__).with_name("ev_adoption_queries.sql")


def main():
    setup, queries = SQL_FILE.read_text(encoding="utf-8").split("-- PART 2. QUERIES")
    db = sqlite3.connect(":memory:")
    # Some SQLite builds lack math functions, so supply the two that are used.
    db.create_function("SQRT", 1, math.sqrt)
    db.create_function("EXP", 1, math.exp)
    db.executescript(setup)

    # Each query starts with a "-- @number question" comment.
    for block in re.split(r"(?m)^-- @", queries)[1:]:
        title, sql = block.split("\n", 1)
        cursor = db.execute(sql[: sql.rindex(";")])
        headers = [column[0] for column in cursor.description]
        rows = [["" if v is None else str(v) for v in row] for row in cursor]
        widths = [max(map(len, column)) for column in zip(headers, *rows)]

        print(f"\n{title}")
        for row in [headers, ["-" * w for w in widths], *rows]:
            print("  ".join(v.ljust(w) for v, w in zip(row, widths)).rstrip())


if __name__ == "__main__":
    main()
