defmodule Courses.Slices.PromoteFromWaitlist.StudentPromoted do
  @derive {Datumo.Event, type: "StudentPromoted", tags: [:course_id, :student_id]}
  defstruct [:course_id, :student_id]
end
