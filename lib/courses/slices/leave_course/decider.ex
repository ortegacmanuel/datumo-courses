defmodule Courses.Slices.LeaveCourse.Decider do
  use Datumo.StateChange

  import Datumo.Query

  alias Courses.Slices.LeaveCourse.{LeaveCourse, StudentLeftCourse}

  @impl true
  def query(%LeaveCourse{course_id: course, student_id: student}),
    do:
      types(["StudentEnrolled", "StudentPromoted", "StudentLeftCourse"])
      |> tags(["course:#{course}", "student:#{student}"])

  @impl true
  def initial_state, do: :out

  @impl true
  def apply_event(_state, %{"event_type" => type})
      when type in ["StudentEnrolled", "StudentPromoted"],
      do: :in

  def apply_event(_state, %{"event_type" => "StudentLeftCourse"}), do: :out

  def apply_event(state, _event), do: state

  @impl true
  def execute(%LeaveCourse{}, :out), do: {:error, :not_enrolled}

  def execute(%LeaveCourse{} = c, :in),
    do: {:ok, [%StudentLeftCourse{course_id: c.course_id, student_id: c.student_id}]}
end
