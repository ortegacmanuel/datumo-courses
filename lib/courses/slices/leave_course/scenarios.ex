defmodule Courses.Slices.LeaveCourse.Scenarios do
  use Datumo.Model.Scenarios, slice: "Leave course"

  alias Courses.Slices.LeaveCourse.LeaveCourse
  alias Courses.Slices.EnrollStudent.StudentEnrolled
  alias Courses.Slices.LeaveCourse.StudentLeftCourse
  alias Courses.Slices.OpenCourse.CourseOpened
  alias Courses.Slices.PromoteFromWaitlist.StudentPromoted

  scenario "An enrolled student leaves" do
    given [
      %CourseOpened{course_id: "c1", title: "Elixir 101", capacity: 1},
      %StudentEnrolled{course_id: "c1", student_id: "bo"}
    ]

    decide %LeaveCourse{course_id: "c1", student_id: "bo"}
    expect {:ok, [%StudentLeftCourse{course_id: "c1", student_id: "bo"}]}
  end

  scenario "A student promoted from the waitlist leaves too" do
    given [
      %CourseOpened{course_id: "c1", title: "Elixir 101", capacity: 1},
      %StudentPromoted{course_id: "c1", student_id: "ana"}
    ]

    decide %LeaveCourse{course_id: "c1", student_id: "ana"}
    expect {:ok, [%StudentLeftCourse{course_id: "c1", student_id: "ana"}]}
  end

  scenario "Only a student in the course can leave it" do
    given [
      %CourseOpened{course_id: "c1", title: "Elixir 101", capacity: 1},
      %StudentEnrolled{course_id: "c1", student_id: "bo"},
      %StudentLeftCourse{course_id: "c1", student_id: "bo"}
    ]

    decide %LeaveCourse{course_id: "c1", student_id: "bo"}
    expect({:error, :not_enrolled}, says: "You aren't in this course.")
  end
end
