defmodule Courses.Slices.PromoteFromWaitlist.Scenarios do
  use Datumo.Model.Scenarios, slice: "Promote from waitlist"

  alias Courses.Slices.PromoteFromWaitlist.PromoteStudent
  alias Courses.Slices.EnrollStudent.StudentEnrolled
  alias Courses.Slices.JoinWaitlist.StudentWaitlisted
  alias Courses.Slices.LeaveCourse.StudentLeftCourse
  alias Courses.Slices.OpenCourse.CourseOpened
  alias Courses.Slices.PromoteFromWaitlist.StudentPromoted

  scenario "The first student waiting takes the freed seat" do
    given [
      %CourseOpened{course_id: "c1", title: "Elixir 101", capacity: 1},
      %StudentEnrolled{course_id: "c1", student_id: "bo"},
      %StudentWaitlisted{course_id: "c1", student_id: "ana"},
      %StudentLeftCourse{course_id: "c1", student_id: "bo"}
    ]

    decide %PromoteStudent{course_id: "c1", student_id: "ana"}
    expect {:ok, [%StudentPromoted{course_id: "c1", student_id: "ana"}]}
  end

  scenario "A seat taken meanwhile isn't free any more" do
    given [
      %CourseOpened{course_id: "c1", title: "Elixir 101", capacity: 1},
      %StudentWaitlisted{course_id: "c1", student_id: "ana"},
      %StudentEnrolled{course_id: "c1", student_id: "cy"}
    ]

    decide %PromoteStudent{course_id: "c1", student_id: "ana"}
    expect({:error, :course_full}, says: "The course is full.")
  end
end
