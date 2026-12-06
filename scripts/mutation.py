"""Mutation testing for the Gleam sources in src/.

Applies one mutation at a time (operator swaps, boolean flips, integer
constants off by one, removed negations and removed pipeline steps), runs
`gleam test` and reports mutants the tests did not catch. Mutants that do not
compile are skipped. Exits with 1 if any mutant survives.

Usage: python3 scripts/mutation.py [--target erlang|javascript]
"""

import argparse
import pathlib
import re
import subprocess
import sys

# Gleam has no angle-bracket generics, so < and > are only comparisons once
# <>, <-, ->, |> and the two-character comparisons are excluded.
MUTATIONS = [
    ("==", "!=", r"=="),
    ("!=", "==", r"!="),
    (">=", ">", r">="),
    ("<=", "<", r"<="),
    (">", ">=", r"(?<![-|=<>])>(?![=>])"),
    ("<", "<=", r"(?<![<])<(?![=>-])"),
    ("&&", "||", r"&&"),
    ("||", "&&", r"\|\|"),
    # gleam format puts spaces around binary operators, which keeps
    # ->, <-, negative numbers and hex digits out of the match.
    ("+", "-", r"(?<= )\+(?= )"),
    ("-", "+", r"(?<= )-(?= )"),
    ("!", "", r"!(?!=)"),
    ("True", "False", r"\bTrue\b"),
    ("False", "True", r"\bFalse\b"),
]


def strip_comment(line):
    """Return the part of the line before a // comment outside strings."""
    in_string = False
    i = 0
    while i < len(line):
        c = line[i]
        if c == "\\" and in_string:
            i += 2
            continue
        if c == '"':
            in_string = not in_string
        elif not in_string and line.startswith("//", i):
            return line[:i]
        i += 1
    return line


def code_spans(line):
    """Yield (start, end) of the parts of the line outside string literals."""
    code = strip_comment(line)
    start, in_string, i = 0, False, 0
    while i < len(code):
        c = code[i]
        if c == "\\" and in_string:
            i += 2
            continue
        if c == '"':
            if not in_string:
                yield start, i
            else:
                start = i + 1
            in_string = not in_string
        i += 1
    if not in_string:
        yield start, len(code)


# Decimal integers only: hex literals such as 0x41 are left alone.
INTEGER = re.compile(r"(?<![\w.])\d[\d_]*(?![\w.])")


def is_pipeline_step(line):
    """A whole `|> f(...)` step on one line, with balanced parentheses."""
    code = strip_comment(line).strip()
    return code.startswith("|> ") and code.count("(") == code.count(")")


def mutants(path):
    lines = path.read_text().splitlines(keepends=True)
    for n, line in enumerate(lines):
        def replaced(a, b, new):
            return "".join(lines[:n] + [line[:a] + new + line[b:]] + lines[n + 1:])

        if is_pipeline_step(line):
            yield n + 1, "remove " + line.strip(), "".join(lines[:n] + lines[n + 1:])
        for start, end in code_spans(line):
            for old, new, pattern in MUTATIONS:
                for m in re.finditer(pattern, line[start:end]):
                    a, b = start + m.start(), start + m.end()
                    yield n + 1, f"{old} -> {new or 'nothing'}", replaced(a, b, new)
            for m in INTEGER.finditer(line[start:end]):
                a, b = start + m.start(), start + m.end()
                value = int(m.group().replace("_", ""))
                yield n + 1, f"{m.group()} -> {value + 1}", replaced(a, b, str(value + 1))


def run_tests(target):
    proc = subprocess.run(
        ["gleam", "test", "--target", target],
        capture_output=True,
        text=True,
        timeout=300,
    )
    out = proc.stdout + proc.stderr
    if "Running " not in out:
        return "invalid"
    return "killed" if proc.returncode != 0 else "survived"


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--target", default="erlang", choices=["erlang", "javascript"])
    args = parser.parse_args()

    if run_tests(args.target) != "survived":
        sys.exit("The test suite must pass before mutation testing.")

    counts = {"killed": 0, "survived": 0, "invalid": 0}
    survivors = []
    for path in sorted(pathlib.Path("src").rglob("*.gleam")):
        original = path.read_text()
        try:
            for line, label, source in mutants(path):
                path.write_text(source)
                result = run_tests(args.target)
                counts[result] += 1
                if result == "survived":
                    survivors.append(f"{path}:{line}: {label}")
        finally:
            path.write_text(original)

    for s in survivors:
        print("survived", s)
    total = counts["killed"] + counts["survived"]
    print(
        f"{counts['killed']}/{total} mutants killed, "
        f"{counts['invalid']} did not compile"
    )
    sys.exit(1 if survivors else 0)


if __name__ == "__main__":
    main()
