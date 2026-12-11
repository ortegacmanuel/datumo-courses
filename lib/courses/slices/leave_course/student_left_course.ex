defmodule Courses.Slices.LeaveCourse.StudentLeftCourse do
  @derive {Datumo.Event, type: "StudentLeftCourse", tags: [:course_id, :student_id]}
  defstruct [:course_id, :student_id]
end
