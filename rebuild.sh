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
  --command "EnrollStudent course_id:string student_id:string:generated" \
  --event "StudentEnrolled course_id:string:tag student_id:string:tag" \
  --access student

# The guide, step 6.
gen datumo.gen.state_change "Leave course" --chapter "Enrollment" \
  --command "LeaveCourse course_id:string student_id:string:generated" \
  --event "StudentLeftCourse course_id:string:tag student_id:string:tag" \
  --access student
gen datumo.gen.state_change "Join waitlist" --chapter "Waitlist" \
  --command "JoinWaitlist course_id:string student_id:string:generated" \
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
  --reads CourseOpened,StudentEnrolled,StudentLeftCourse,StudentPromoted --access public \
  --returns list --fields "course_id:string title:string capacity:integer seated:integer"

# A student's own courses, scoped by who asks (the home's view).
gen datumo.gen.state_view "My courses" --chapter "Enrollment" \
  --reads CourseOpened,StudentEnrolled,StudentLeftCourse,StudentPromoted,StudentWaitlisted \
  --access student --returns list --fields "course_id:string title:string status:string" \
  --args "student_id:string"

# The model's words: a status's, and every refusal's.
gen datumo.gen.words label status "Status" --value enrolled=Enrolled --value "waitlisted=On the waitlist"
gen datumo.gen.words message no_seats "A course needs at least one seat."
gen datumo.gen.words message no_such_course "There's no such course."
gen datumo.gen.words message course_full "The course is full: join its waitlist."
gen datumo.gen.words message already_enrolled "You're already in this course."
gen datumo.gen.words message too_many_courses "You're in as many courses as you may take."
gen datumo.gen.words message not_enrolled "You aren't in this course."
gen datumo.gen.words message seats_free "The course has seats: enroll instead."
gen datumo.gen.words message already_waiting "You're already on its waitlist."

# Who uses it: each access, in words; a student's home, chosen.
gen datumo.gen.actor student "Student" --home-view "My courses" --home-view "Course catalogue"
gen datumo.gen.actor admin "Administrator"
gen datumo.gen.actor public "Visitor"

# Who signs in: datumo_auth, an account per person and its roles. Its
# package from the Datumo being tested when there's one (--datumo-path).
datumo_path=$(sed -n 's/.*--datumo-path[ =]\([^ ]*\).*/\1/p' <<<"${DATUMO_NEW_ARGS:-}")
if [ -n "$datumo_path" ]; then
  auth_deps="{:datumo_auth, path: \"$datumo_path/packs/auth\"},\\n\\1{:datumo_mail, path: \"$datumo_path/capabilities/mail\", override: true},"
else
  auth_deps='{:datumo_auth, "~> 0.1.3"},'
fi
sed -i "s|^\(\s*\){:datumo, \(.*\)$|&\n\1$auth_deps|" mix.exs
mix deps.get >/dev/null
gen datumo.pack.install Datumo.Auth --version 1 --set roles=admin,student --set session=auth_token

# The model is the generators', so it's the same as this repository's.
diff -u "$REPO/lib/courses/model.ex" lib/courses/model.ex
echo "rebuild: the generators wrote this repository's model.ex"

# A person's part: the scenarios and the leaves, from this repository.
git init -q && git add -A && git -c user.name=rebuild -c user.email=rebuild@example.com commit -qm generated
cp -r "$REPO/lib/courses/slices/." lib/courses/slices/
cp "$REPO/lib/courses/packs/auth.ex" lib/courses/packs/auth.ex
cp "$REPO/lib/courses/identity.ex" lib/courses/identity.ex
# The app's own: personal data kept in a vault (in memory for the tests), and
# Swoosh without an HTTP client (version 1 of the pack sends no mail).
{ echo; grep -A3 'config :courses, :personal' "$REPO/config/test.exs"; } >>config/test.exs
sed -i 's|^# Import environment specific config.|config :swoosh, :api_client, false\n\n&|' config/config.exs
sed -i 's|^\(\s*\)store: &fact_db/0,$|&\n\1personal: Application.fetch_env!(:courses, :personal),|' lib/courses/application.ex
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
