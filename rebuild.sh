#!/usr/bin/env bash
# This app, rebuilt from nothing the way the guide "Building Courses" builds
# it: a new app, the guide's generator calls, then this repository's
# scenarios and leaves. Run by Datumo's CI on every push and release.
#
# It checks that, with the Datumo being tested:
#   * the generators write the same model.ex as this repository's;
#   * this repository's code is still as the generators write it
#     (mix datumo.check), its scenarios pass (mix test), and every slice is
#     done;
#   * no deployed event changed (mix datumo.freeze --check).
#
#   ./rebuild.sh [WORKDIR]
#   DATUMO_NEW="mix datumo.new" by default; Datumo's CI passes its own
#   installer and --datumo-path in DATUMO_NEW_ARGS.
set -euo pipefail

REPO=$(cd "$(dirname "$0")" && pwd)
WORK=${1:-$(mktemp -d)}
APP="$WORK/courses"
DATUMO_NEW=${DATUMO_NEW:-mix datumo.new}

rm -rf "$APP"
# shellcheck disable=SC2086
$DATUMO_NEW "$APP" --install ${DATUMO_NEW_ARGS:-}
cd "$APP"

gen() { mix "$@"; }

# Who uses it: each access, in words, first, so the steps can name its
# people (`--by`). Where each starts is derived.
gen datumo.gen.actor admin "Administrator"
# Its people (Datumo 0.7.105): a lane each in the IDE, `Bo (Student)`;
# each step says who with `by`.
gen datumo.gen.actor student "Student" --person Ana --person Bo --person Cy --person Dee
gen datumo.gen.actor public "Visitor"

# The guide, step 2.
gen datumo.gen.state_change "Open course" --chapter "Enrollment" \
  --command "OpenCourse course_id:string:generated title:string capacity:integer" \
  --event "CourseOpened course_id:string:tag title:string capacity:integer" \
  --access admin --screen "Open a course"
gen datumo.gen.state_change "Enroll student" --chapter "Enrollment" \
  --command "EnrollStudent course_id:string student_id:string:generated" \
  --event "StudentEnrolled course_id:string:tag student_id:string:tag" \
  --access student --screen "Enroll in a course" --by Ana

# The guide, step 6.
gen datumo.gen.state_change "Leave course" --chapter "Enrollment" \
  --command "LeaveCourse course_id:string student_id:string:generated" \
  --event "StudentLeftCourse course_id:string:tag student_id:string:tag" \
  --access student --screen "My courses" --by Ana
gen datumo.gen.state_change "Join waitlist" --chapter "Waitlist" \
  --command "JoinWaitlist course_id:string student_id:string:generated" \
  --event "StudentWaitlisted course_id:string:tag student_id:string:tag" \
  --access student --screen "Join the waitlist" --by Dee
gen datumo.gen.state_view "Seats to fill" --chapter "Waitlist" \
  --reads CourseOpened,StudentEnrolled,StudentLeftCourse,StudentWaitlisted
gen datumo.gen.automation "Promote from waitlist" --chapter "Waitlist" \
  --processor "Waitlist promoter" --todo "Seats to fill" \
  --command "PromoteStudent course_id:string student_id:string" \
  --event "StudentPromoted course_id:string:tag student_id:string:tag" --by Dee
gen datumo.gen.reads "Seats to fill" StudentPromoted

# The pages' view: every course, its seats taken (its shape in the model).
# Told right after opening a course (Datumo 0.7.97): that step reads only
# CourseOpened; what's told later, it reads on its repeats.
gen datumo.gen.state_view "Course catalogue" --chapter "Enrollment" --after "Open course" \
  --reads CourseOpened,StudentEnrolled,StudentLeftCourse,StudentPromoted --access public \
  --returns list --fields "course_id:string title:string capacity:integer seated:integer next_step:string" \
  --next-step next_step

# A student's own courses, scoped by who asks (the home's view), told
# right after enrolling.
gen datumo.gen.state_view "My courses" --chapter "Enrollment" --after "Enroll student" \
  --reads CourseOpened,StudentEnrolled,StudentLeftCourse,StudentPromoted,StudentWaitlisted \
  --access student --returns list --fields "course_id:string title:string status:string" \
  --args "student_id:string" --by Ana

# Who signs in: datumo_auth, an account per person and its roles. Its
# package from the Datumo being tested when there's one (--datumo-path).
datumo_path=$(sed -n 's/.*--datumo-path[ =]\([^ ]*\).*/\1/p' <<<"${DATUMO_NEW_ARGS:-}")
if [ -n "$datumo_path" ]; then
  auth_deps="{:datumo_auth, path: \"$datumo_path/packs/auth\"},"
else
  auth_deps='{:datumo_auth, "~> 0.1.4"},'
fi
sed -i "s|^\(\s*\){:datumo, \(.*\)$|&\n\1$auth_deps|" mix.exs
mix deps.get >/dev/null
gen datumo.pack.install Datumo.Auth --version 1 --set roles=admin,student --set session=auth_token \
  --access "Register account=public"

# The model is the generators', so it's the same as this repository's.
# Each step's screen is the generators' (Datumo 0.7.102): --screen where it
# isn't the title, the title by default for the views a person sees.
# What a person writes in model.ex, not the generators: the inline scenarios (leaves, like
# the slices' scenarios.ex) and the story: the example values on the command,
# event and read model lines, each step's reads, the to-do row, and the
# repeats that retell a step (Datumo 0.7.92, 0.7.94). A line is compared by
# its element and its field names; the rest must be the generators', line
# for line. The command and event modules are derived from their lines
# (Datumo 0.7.95): no file holds them.
cat > "$WORK/normalize.py" <<'PY'
import re, sys

def depth_scan(text):
    """Top-level `key:` names of a keyword list, outside brackets and strings."""
    keys, depth, i, start, in_str = [], 0, 0, True, False
    while i < len(text):
        c = text[i]
        if in_str:
            if c == "\\": i += 1
            elif c == '"': in_str = False
        elif c == '"': in_str = True
        elif c in "([{": depth += 1
        elif c in ")]}": depth -= 1
        elif c == "," and depth == 0: start = True
        elif start and not c.isspace():
            m = re.match(r"(\w+): ", text[i:])
            if m: keys.append(m.group(1))
            start = False
        i += 1
    return keys

def balance(text):
    return sum(text.count(o) - text.count(c) for o, c in ("()", "[]", "{}"))

def fields(body):
    m = re.search(r"\bfields: \[", body)
    if m:
        inner, depth = "", 1
        for c in body[m.end():]:
            depth += c in "([{"
            depth -= c in ")]}"
            if depth == 0: break
            inner += c
        return depth_scan(inner)
    return [k for k in depth_scan(body) if k not in ("name",)]

def first_row(body):
    m = re.search(r"\brows?: \[", body)
    if not m:
        return []
    rest = body[m.end():].lstrip()
    if not rest.startswith("["):
        if body[m.start():].startswith("rows"):
            return []
        rest = "[" + rest
    inner, depth = "", 0
    for c in rest:
        depth += c in "([{"
        depth -= c in ")]}"
        inner += c
        if depth == 0:
            break
    return depth_scan(inner[1:-1])

def view_fields(body):
    return fields(body) if re.search(r"\bfields: \[", body) else first_row(body)

def statement(lines, i):
    stmt = lines[i]
    while stmt.rstrip().endswith(",") or balance(stmt) > 0:
        i += 1
        stmt += "\n" + lines[i]
    return stmt, i

def normalize(s):
    s = re.sub(r"\n\n( *)scenarios do\n.*?\n\1end\n", "\n", s, flags=re.S)
    s = re.sub(r"\n *#[^\n]*", "", s)
    lines, out, i = s.split("\n"), [], 0
    while i < len(lines):
        line = lines[i]
        m = re.match(r"^( *)repeats .* do$", line)
        if m:
            while out and out[-1].strip().startswith("#"): out.pop()
            indent = m.group(1)
            while lines[i] != indent + "end": i += 1
            i += 1
            continue
        if re.match(r"^ *reads ", line):
            _, i = statement(lines, i)
            i += 1
            continue
        m = re.match(r'^( *)todo ("[^"]*")', line)
        if m:
            _, i = statement(lines, i)
            out.append(f"{m.group(1)}todo {m.group(2)}")
            i += 1
            continue
        m = re.match(r"^( *)read_model ([\w.]+)(.*)$", line)
        if m:
            stmt, i = statement(lines, i)
            body = stmt[len(m.group(1) + "read_model " + m.group(2)):].lstrip(",")
            out.append(f"{m.group(1)}read_model {m.group(2)} ({', '.join(view_fields(body))})")
            i += 1
            continue
        m = re.match(r"^( *)(command|event) ([\w.]+)(.*)$", line)
        if m:
            stmt, i = statement(lines, i)
            body = stmt[len(m.group(1) + m.group(2) + " " + m.group(3)):].lstrip(",")
            out.append(f"{m.group(1)}{m.group(2)} {m.group(3)} ({', '.join(fields(body))})")
        else:
            out.append(line)
        i += 1
    # Blank lines are the formatter's: a line with its values on several
    # lines gets them around it.
    return "\n".join(l for l in out if l.strip()) + "\n"

sys.stdout.write(normalize(open(sys.argv[1]).read()))
PY
python3 "$WORK/normalize.py" "$REPO/lib/courses/model.ex" > "$WORK/model.repo.ex"
python3 "$WORK/normalize.py" lib/courses/model.ex > "$WORK/model.generated.ex"
diff -u "$WORK/model.generated.ex" "$WORK/model.repo.ex"
echo "rebuild: the generators wrote this repository's model.ex (inline scenarios and the story aside)"

# A person's part: the scenarios and the leaves, from this repository.
git init -q && git add -A && git -c user.name=rebuild -c user.email=rebuild@example.com commit -qm generated
cp "$REPO/lib/courses/model.ex" lib/courses/model.ex
# Their scenarios are inline in model.ex: the generators' draft file goes.
rm -f lib/courses/slices/open_course/scenarios.ex lib/courses/slices/course_catalogue/scenarios.ex
# Their generated fields come from the id and the actor, said on the lines
# (`generated("c1", :id)`): the generators' Input stubs go.
rm -f lib/courses/slices/*/input.ex
cp -r "$REPO/lib/courses/slices/." lib/courses/slices/
cp "$REPO/lib/courses/packs/auth.ex" lib/courses/packs/auth.ex
cp "$REPO/lib/courses/identity.ex" lib/courses/identity.ex
cp "$REPO/priv/datumo/events.lock.json" priv/datumo/events.lock.json

mix compile --warnings-as-errors
mix format --check-formatted
mix test
mix datumo.check
for slice in "Open course" "Enroll student" "Leave course" "Join waitlist" "Seats to fill" "Promote from waitlist" "Course catalogue" "My courses"; do
  mix datumo.done "$slice"
done
mix datumo.freeze --check

echo "rebuild: Courses rebuilt from nothing, green"
