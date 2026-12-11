defmodule Courses.Slices.JoinWaitlist.StudentWaitlisted do
  @derive {Datumo.Event, type: "StudentWaitlisted", tags: [:course_id, :student_id]}
  defstruct [:course_id, :student_id]
end
