defmodule Courses.Slices.PromoteFromWaitlist.Processor do
  use Datumo.Processor

  alias Courses.Slices.PromoteFromWaitlist.PromoteStudent

  @impl true
  def work(%{course_id: course, student_id: student}),
    do: {:ok, %PromoteStudent{course_id: course, student_id: student}}
end
