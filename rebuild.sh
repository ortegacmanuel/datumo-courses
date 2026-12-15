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

# The guide, step 2.
gen datumo.gen.state_change "Open course" --chapter "Enrollment" \
  --command "OpenCourse course_id:string:generated title:string capacity:integer" \
  --event "CourseOpened course_id:string:tag title:string capacity:integer" \
  --access admin
gen datumo.gen.state_change "Enroll student" --chapter "Enrollment" \
  --command "EnrollStudent course_id:string student_id:string" \
  --event "StudentEnrolled course_id:string:tag student_id:string:tag" \
  --access student

# The guide, step 6.
gen datumo.gen.state_change "Leave course" --chapter "Enrollment" \
  --command "LeaveCourse course_id:string student_id:string" \
  --event "StudentLeftCourse course_id:string:tag student_id:string:tag" \
  --access student
gen datumo.gen.state_change "Join waitlist" --chapter "Waitlist" \
  --command "JoinWaitlist course_id:string student_id:string" \
  --event "StudentWaitlisted course_id:string:tag student_id:string:tag" \
  --access student
gen datumo.gen.state_view "Seats to fill" --chapter "Waitlist" \
  --reads CourseOpened,StudentEnrolled,StudentLeftCourse,StudentWaitlisted
gen datumo.gen.automation "Promote from waitlist" --chapter "Waitlist" \
  --processor "Waitlist promoter" --todo "Seats to fill" \
  --command "PromoteStudent course_id:string student_id:string" \
  --event "StudentPromoted course_id:string:tag student_id:string:tag"
gen datumo.gen.reads "Seats to fill" StudentPromoted

# The pages' view: every course, its seats taken (its shape in the model).
gen datumo.gen.state_view "Course catalogue" --chapter "Enrollment" \
  --reads CourseOpened,StudentEnrolled,StudentLeftCourse,StudentPromoted --access student \
  --returns list --fields "course_id:string title:string capacity:integer seated:integer"

# The model is the generators', so it's the same as this repository's.
diff -u "$REPO/lib/courses/model.ex" lib/courses/model.ex
echo "rebuild: the generators wrote this repository's model.ex"

# A person's part: the scenarios and the leaves, from this repository.
git init -q && git add -A && git -c user.name=rebuild -c user.email=rebuild@example.com commit -qm generated
cp -r "$REPO/lib/courses/slices/." lib/courses/slices/
cp "$REPO/priv/datumo/events.lock.json" priv/datumo/events.lock.json

mix compile --warnings-as-errors
mix format --check-formatted
mix test
mix datumo.check
for slice in "Open course" "Enroll student" "Leave course" "Join waitlist" "Seats to fill" "Promote from waitlist" "Course catalogue"; do
  mix datumo.done "$slice"
done
mix datumo.freeze --check

echo "rebuild: Courses rebuilt from nothing, green"
