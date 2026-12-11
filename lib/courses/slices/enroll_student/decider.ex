defmodule Courses.Slices.EnrollStudent.Decider do
  use Datumo.StateChange

  alias Courses.Slices.EnrollStudent.EnrollStudent

  @impl true
  def query(%EnrollStudent{} = _command),
    do: raise(Datumo.NotWritten, "Enroll student: query/1, the events this decision reads")

  @impl true
  def initial_state,
    do: raise(Datumo.NotWritten, "Enroll student: initial_state/0")

  @impl true
  def apply_event(_state, %{"event_type" => "StudentEnrolled"}),
    do: raise(Datumo.NotWritten, "Enroll student: apply_event/2 for StudentEnrolled")

  def apply_event(state, _event), do: state

  @impl true
  def execute(%EnrollStudent{} = _command, _state),
    do: raise(Datumo.NotWritten, "Enroll student: execute/2, the decision")
end
