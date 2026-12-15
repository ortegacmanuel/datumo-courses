defmodule Courses.Slices.MyCourses.Scenarios do
  use Datumo.Model.Scenarios, slice: "My courses"

  alias Courses.Slices.EnrollStudent.StudentEnrolled
  alias Courses.Slices.JoinWaitlist.StudentWaitlisted
  alias Courses.Slices.LeaveCourse.StudentLeftCourse
  alias Courses.Slices.OpenCourse.CourseOpened
  alias Courses.Slices.PromoteFromWaitlist.StudentPromoted

  scenario "A student's courses: where they have a seat, where they wait" do
    given [
      %CourseOpened{course_id: "c1", title: "Elixir 101", capacity: 1},
      %CourseOpened{course_id: "c2", title: "Phoenix", capacity: 1},
      %CourseOpened{course_id: "c3", title: "Ecto", capacity: 5},
      %StudentEnrolled{course_id: "c2", student_id: "bo"},
      %StudentEnrolled{course_id: "c1", student_id: "ana"},
      %StudentWaitlisted{course_id: "c2", student_id: "ana"},
      %StudentEnrolled{course_id: "c3", student_id: "bo"}
    ]

    read %{student_id: "ana"}

    expect [
      %{course_id: "c1", title: "Elixir 101", status: "enrolled"},
      %{course_id: "c2", title: "Phoenix", status: "waitlisted"}
    ]
  end

  scenario "Promoted from the waitlist, a seat" do
    given [
      %CourseOpened{course_id: "c2", title: "Phoenix", capacity: 1},
      %StudentWaitlisted{course_id: "c2", student_id: "ana"},
      %StudentPromoted{course_id: "c2", student_id: "ana"}
    ]

    read %{student_id: "ana"}
    expect [%{course_id: "c2", title: "Phoenix", status: "enrolled"}]
  end

  scenario "A course left is no longer theirs" do
    given [
      %CourseOpened{course_id: "c1", title: "Elixir 101", capacity: 1},
      %StudentEnrolled{course_id: "c1", student_id: "ana"},
      %StudentLeftCourse{course_id: "c1", student_id: "ana"}
    ]

    read %{student_id: "ana"}
    expect []
  end
end
