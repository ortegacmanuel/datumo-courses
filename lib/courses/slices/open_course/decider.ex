defmodule Courses.Slices.OpenCourse.Decider do
  use Datumo.StateChange

  alias Courses.Slices.OpenCourse.OpenCourse

  @impl true
  def query(%OpenCourse{} = _command),
    do: raise(Datumo.NotWritten, "Open course: query/1, the events this decision reads")

  @impl true
  def initial_state,
    do: raise(Datumo.NotWritten, "Open course: initial_state/0")

  @impl true
  def apply_event(_state, %{"event_type" => "CourseOpened"}),
    do: raise(Datumo.NotWritten, "Open course: apply_event/2 for CourseOpened")

  def apply_event(state, _event), do: state

  @impl true
  def execute(%OpenCourse{} = _command, _state),
    do: raise(Datumo.NotWritten, "Open course: execute/2, the decision")
end
