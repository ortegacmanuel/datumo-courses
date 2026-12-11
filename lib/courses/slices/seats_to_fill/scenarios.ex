defmodule Courses.Slices.SeatsToFill.Scenarios do
  use Datumo.Model.Scenarios, slice: "Seats to fill"

  alias Courses.Slices.EnrollStudent.StudentEnrolled
  alias Courses.Slices.JoinWaitlist.StudentWaitlisted
  alias Courses.Slices.LeaveCourse.StudentLeftCourse
  alias Courses.Slices.OpenCourse.CourseOpened
  alias Courses.Slices.PromoteFromWaitlist.StudentPromoted

  scenario "A freed seat goes to the first student waiting" do
    given [
      %CourseOpened{course_id: "c1", title: "Elixir 101", capacity: 1},
      %StudentEnrolled{course_id: "c1", student_id: "bo"},
      %StudentWaitlisted{course_id: "c1", student_id: "ana"},
      %StudentWaitlisted{course_id: "c1", student_id: "cy"},
      %StudentLeftCourse{course_id: "c1", student_id: "bo"}
    ]

    read nil
    expect [%{course_id: "c1", student_id: "ana"}]
  end

  scenario "A full course has no seat to fill" do
    given [
      %CourseOpened{course_id: "c1", title: "Elixir 101", capacity: 1},
      %StudentEnrolled{course_id: "c1", student_id: "bo"},
      %StudentWaitlisted{course_id: "c1", student_id: "ana"}
    ]

    read nil
    expect []
  end

  scenario "A promoted student fills the seat" do
    given [
      %CourseOpened{course_id: "c1", title: "Elixir 101", capacity: 1},
      %StudentEnrolled{course_id: "c1", student_id: "bo"},
      %StudentWaitlisted{course_id: "c1", student_id: "ana"},
      %StudentLeftCourse{course_id: "c1", student_id: "bo"},
      %StudentPromoted{course_id: "c1", student_id: "ana"}
    ]

    read nil
    expect []
  end
end
