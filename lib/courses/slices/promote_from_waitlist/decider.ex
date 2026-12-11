defmodule Courses.Slices.PromoteFromWaitlist.Decider do
  use Datumo.StateChange

  import Datumo.Query

  alias Courses.Slices.PromoteFromWaitlist.{PromoteStudent, StudentPromoted}

  # The row said a seat was free; the decision checks it again, since a
  # student may have enrolled in the meantime.
  @impl true
  def query(%PromoteStudent{course_id: course}),
    do:
      types(["CourseOpened", "StudentEnrolled", "StudentPromoted", "StudentLeftCourse"])
      |> tags(["course:#{course}"])

  @impl true
  def initial_state, do: %{capacity: 0, seated: 0}

  @impl true
  def apply_event(state, %{"event_type" => "CourseOpened", "event_data" => d}),
    do: %{state | capacity: d["capacity"]}

  def apply_event(state, %{"event_type" => type})
      when type in ["StudentEnrolled", "StudentPromoted"],
      do: %{state | seated: state.seated + 1}

  def apply_event(state, %{"event_type" => "StudentLeftCourse"}),
    do: %{state | seated: state.seated - 1}

  def apply_event(state, _event), do: state

  @impl true
  def execute(%PromoteStudent{}, %{seated: seated, capacity: capacity}) when seated >= capacity,
    do: {:error, :course_full}

  def execute(%PromoteStudent{} = c, _state),
    do: {:ok, [%StudentPromoted{course_id: c.course_id, student_id: c.student_id}]}
end
