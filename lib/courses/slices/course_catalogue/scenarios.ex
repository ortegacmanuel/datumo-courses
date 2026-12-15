defmodule Courses.Slices.CourseCatalogue.Scenarios do
  use Datumo.Model.Scenarios, slice: "Course catalogue"

  alias Courses.Slices.EnrollStudent.StudentEnrolled
  alias Courses.Slices.LeaveCourse.StudentLeftCourse
  alias Courses.Slices.OpenCourse.CourseOpened
  alias Courses.Slices.PromoteFromWaitlist.StudentPromoted

  scenario "Every course, with its seats taken" do
    given [
      %CourseOpened{course_id: "c2", title: "Phoenix", capacity: 10},
      %CourseOpened{course_id: "c1", title: "Elixir 101", capacity: 2},
      %StudentEnrolled{course_id: "c1", student_id: "ana"},
      %StudentEnrolled{course_id: "c1", student_id: "bo"},
      %StudentLeftCourse{course_id: "c1", student_id: "bo"},
      %StudentPromoted{course_id: "c1", student_id: "cy"}
    ]

    read nil

    expect [
      %{course_id: "c1", title: "Elixir 101", capacity: 2, seated: 2, next_step: "Join waitlist"},
      %{course_id: "c2", title: "Phoenix", capacity: 10, seated: 0, next_step: "Enroll student"}
    ]
  end

  scenario "No course opened, an empty catalogue" do
    given []
    read nil
    expect []
  end
end
