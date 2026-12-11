defmodule Courses.Slices.JoinWaitlist.Decider do
  use Datumo.StateChange

  import Datumo.Query

  alias Courses.Slices.JoinWaitlist.{JoinWaitlist, StudentWaitlisted}

  @impl true
  def query(%JoinWaitlist{course_id: course}),
    do:
      types([
        "CourseOpened",
        "StudentEnrolled",
        "StudentPromoted",
        "StudentLeftCourse",
        "StudentWaitlisted"
      ])
      |> tags(["course:#{course}"])

  @impl true
  def initial_state, do: %{capacity: nil, seated: MapSet.new(), waiting: MapSet.new()}

  @impl true
  def apply_event(state, %{"event_type" => "CourseOpened", "event_data" => d}),
    do: %{state | capacity: d["capacity"]}

  def apply_event(state, %{"event_type" => type, "event_data" => d})
      when type in ["StudentEnrolled", "StudentPromoted"],
      do: %{state | seated: MapSet.put(state.seated, d["student_id"])}

  def apply_event(state, %{"event_type" => "StudentLeftCourse", "event_data" => d}),
    do: %{state | seated: MapSet.delete(state.seated, d["student_id"])}

  def apply_event(state, %{"event_type" => "StudentWaitlisted", "event_data" => d}),
    do: %{state | waiting: MapSet.put(state.waiting, d["student_id"])}

  def apply_event(state, _event), do: state

  @impl true
  def execute(%JoinWaitlist{} = c, state) do
    cond do
      state.capacity == nil -> {:error, :no_such_course}
      MapSet.member?(state.waiting, c.student_id) -> {:error, :already_waiting}
      MapSet.size(state.seated) < state.capacity -> {:error, :seats_free}
      true -> {:ok, [%StudentWaitlisted{course_id: c.course_id, student_id: c.student_id}]}
    end
  end
end
