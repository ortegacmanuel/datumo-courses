defmodule Courses.Slices.LeaveCourse.Decider do
  use Datumo.StateChange

  alias Courses.Slices.LeaveCourse.LeaveCourse

  @impl true
  def query(%LeaveCourse{} = _command),
    do: raise(Datumo.NotWritten, "Leave course: query/1, the events this decision reads")

  @impl true
  def initial_state,
    do: raise(Datumo.NotWritten, "Leave course: initial_state/0")

  @impl true
  def apply_event(_state, %{"event_type" => "StudentLeftCourse"}),
    do: raise(Datumo.NotWritten, "Leave course: apply_event/2 for StudentLeftCourse")

  def apply_event(state, _event), do: state

  @impl true
  def execute(%LeaveCourse{} = _command, _state),
    do: raise(Datumo.NotWritten, "Leave course: execute/2, the decision")
end
