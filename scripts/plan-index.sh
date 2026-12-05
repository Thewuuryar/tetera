#!/bin/sh
# Generates docs/plans/_index.md: one row per plan file under docs/plans/ (not _index.md or CONTEXT.md) with its status,
# its title and how many steps are done and open.
#   status: the "status:" line of the file's front matter (proposed, accepted, in-progress, done or reference);
#           a file with no front matter or no "status:" counts as proposed; any other value fails.
#   title:  the first line that starts with "# ".
#   steps:  "- [x] " or "- [ ] " lines followed by "**" (old plans) or "N. " (plan-doc plans); other checkboxes do not count.
# Usage: scripts/plan-index.sh            (rewrites docs/plans/_index.md)
#        scripts/plan-index.sh --check    (writes nothing; exits 1 if _index.md is missing or out of date)
#        scripts/plan-index.sh --lint FILE...
#                                 (writes nothing, not even _index.md; prints "FILE:LINE: problem" and exits 1 if any, else 0)
#   --lint problems (lines inside ``` fences are skipped):
#     - no front matter "status:", no line starting "Goal:", "Branch:" or "Base:", or no "Next: [..](..)" / "Next: none" line;
#     - an open old-format step ("- [ ] **");
#     - an open numbered step ("- [ ] N. ") whose block (up to the next "- [" or "## " line) lacks a
#       "Files:", "Change:", "Done when:", "Risk:" or "Escalate if:" line;
#     - "as needed", "TBD", "etc." or "handle edge cases" in an open step's block, outside backticks;
#     - a backticked path (with a "/") on a "Modify:", "Delete:" or "Test:" line of an open step that does not exist
#       (a trailing ":<lines>" or " (...)" is cut; a path on a "Create:" line of any file under docs/plans/ is not reported).
cd "$(dirname "$0")/.." || exit 2
python3 - "$@" <<'PY'
import os, re, sys

OUT = "docs/plans/_index.md"
VALID = ("proposed", "accepted", "in-progress", "done", "reference")

files = []
for root, dirs, names in os.walk("docs/plans"):
    files += [os.path.join(root, n) for n in names if n.endswith(".md") and n not in ("_index.md", "CONTEXT.md")]
files.sort()

if sys.argv[1:2] == ["--lint"]:
    REQUIRED = ("Files:", "Change:", "Done when:", "Risk:", "Escalate if:")
    BANNED = (
        (r"as needed", "as needed"),
        (r"\bTBD\b", "TBD"),
        (r"\betc\.", "etc."),
        (r"handle edge cases", "handle edge cases"),
    )

    def lead(label):
        return re.compile(r"^\s*(?:[-*]\s+)?" + re.escape(label))

    def path_of(tok):
        tok = re.sub(r"\s*\(.*$", "", tok.strip())
        return re.sub(r":[\d,\s-]+$", "", tok)

    def ticks(line):
        return re.findall(r"`([^`]+)`", line)

    created = set()
    for root, dirs, names in os.walk("docs/plans"):
        for n in names:
            if n.endswith(".md"):
                for line in open(os.path.join(root, n), encoding="utf-8"):
                    if lead("Create:").match(line):
                        created.update(path_of(t) for t in ticks(line))

    problems = 0

    def report(f, n, msg):
        global problems
        print(f"{f}:{n}: {msg}")
        problems += 1

    for f in sys.argv[2:]:
        try:
            raw = open(f, encoding="utf-8").read()
        except OSError as e:
            report(f, 0, f"cannot read file: {e.strerror}")
            continue
        fm = re.match(r"---\n(.*?)\n---\n", raw, re.S)
        if not (fm and re.search(r"^status:", fm.group(1), re.M)):
            report(f, 1, "no front matter status:")
        lines, fenced = [], False
        for n, line in enumerate(raw.split("\n"), 1):
            if line.startswith("```"):
                fenced = not fenced
            elif not fenced:
                lines.append((n, line))
        for label in ("Goal:", "Branch:", "Base:"):
            if not any(l.startswith(label) for _, l in lines):
                report(f, 1, f"no {label} line")
        if not any(re.search(r"Next: (\[.+\]\(.+\)|none)", l) for _, l in lines):
            report(f, 1, "no Next: [..](..) or Next: none")
        i = 0
        while i < len(lines):
            n, line = lines[i]
            old = re.match(r"- \[ \] \*\*", line)
            if not (old or re.match(r"- \[ \] \d+\. ", line)):
                i += 1
                continue
            j = i + 1
            while j < len(lines) and not re.match(r"- \[|## ", lines[j][1]):
                j += 1
            block = lines[i:j]
            i = j
            if old:
                report(f, n, "old-format step (use \"- [ ] N. Title\")")
                continue
            for label in REQUIRED:
                rx = lead(label)
                if not any(rx.match(l) for _, l in block):
                    report(f, n, f"step lacks {label} line")
            for bn, l in block:
                plain = re.sub(r"`[^`]*`", "", l)
                for rx, name in BANNED:
                    if re.search(rx, plain, re.I if name != "TBD" else 0):
                        report(f, bn, f"banned phrase \"{name}\"")
                if any(lead(k).match(l) for k in ("Modify:", "Delete:", "Test:")):
                    for t in ticks(l):
                        p = path_of(t)
                        if "/" in p and not os.path.exists(p) and p not in created:
                            report(f, bn, f"path does not exist: {p}")
    sys.exit(1 if problems else 0)

bad = 0
rows = []
for f in files:
    text = open(f, encoding="utf-8").read()
    status = "proposed"
    fm = re.match(r"---\n(.*?)\n---\n", text, re.S)
    if fm:
        m = re.search(r"^status:[ \t]*(.*?)[ \t]*$", fm.group(1), re.M)
        if m:
            status = m.group(1)
    if status not in VALID:
        print(f"{f}: invalid status {status}")
        bad += 1
        continue
    title = re.search(r"^# (.*?)\s*$", text, re.M)
    title = title.group(1) if title else os.path.basename(f)
    done = len(re.findall(r"^- \[x\] (?:\*\*|\d+\. )", text, re.M))
    todo = len(re.findall(r"^- \[ \] (?:\*\*|\d+\. )", text, re.M))
    rows.append((os.path.relpath(f, "docs/plans"), title.replace("|", "\\|"), status, done, todo))
if bad:
    sys.exit(1)

out = [
    "# Plans index",
    "",
    "Generated by `scripts/plan-index.sh`; do not edit by hand. A step is done when its box is ticked in its plan file.",
    "",
    "| Plan | Status | Done | Open | Total |",
    "| --- | --- | --- | --- | --- |",
]
for path, title, status, done, todo in rows:
    out.append(f"| [{title}]({path}) | {status} | {done} | {todo} | {done + todo} |")
d, o = sum(r[3] for r in rows), sum(r[4] for r in rows)
out.append(f"| **Total** | | {d} | {o} | {d + o} |")
text = "\n".join(out) + "\n"

if "--check" in sys.argv[1:]:
    try:
        same = open(OUT, encoding="utf-8").read() == text
    except OSError:
        same = False
    if not same:
        print(f"{OUT} is out of date: run scripts/plan-index.sh")
        sys.exit(1)
else:
    open(OUT, "w", encoding="utf-8").write(text)
PY
