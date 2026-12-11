defmodule Courses.Slices.EnrollStudent.StudentEnrolled do
  @derive {Datumo.Event, type: "StudentEnrolled", tags: [:course_id, :student_id]}
  defstruct [:course_id, :student_id]
end
