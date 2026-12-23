defmodule Courses.Slices.JoinWaitlist.Scenarios do
  use Datumo.Model.Scenarios, slice: "Join waitlist"

  alias Courses.Slices.JoinWaitlist.JoinWaitlist
  alias Courses.Slices.EnrollStudent.StudentEnrolled
  alias Courses.Slices.JoinWaitlist.StudentWaitlisted
  alias Courses.Slices.OpenCourse.CourseOpened

  scenario "A full course has a waitlist" do
    given [
      %CourseOpened{course_id: "c1", title: "Elixir 101", capacity: 1},
      %StudentEnrolled{course_id: "c1", student_id: "bo"}
    ]

    decide %JoinWaitlist{course_id: "c1", student_id: "ana"}
    expect {:ok, [%StudentWaitlisted{course_id: "c1", student_id: "ana"}]}
  end

  scenario "A course with a free seat has no waitlist" do
    given [%CourseOpened{course_id: "c1", title: "Elixir 101", capacity: 2}]
    decide %JoinWaitlist{course_id: "c1", student_id: "ana"}
    expect({:error, :seats_free}, says: "The course has seats: enroll instead.")
  end

  scenario "A student waits once" do
    given [
      %CourseOpened{course_id: "c1", title: "Elixir 101", capacity: 1},
      %StudentEnrolled{course_id: "c1", student_id: "bo"},
      %StudentWaitlisted{course_id: "c1", student_id: "ana"}
    ]

    decide %JoinWaitlist{course_id: "c1", student_id: "ana"}
    expect({:error, :already_waiting}, says: "You're already on its waitlist.")
  end

  scenario "There's no such course to wait for" do
    given []
    decide %JoinWaitlist{course_id: "c1", student_id: "ana"}
    expect({:error, :no_such_course}, says: "There's no such course.")
  end
end
