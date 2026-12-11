defmodule Courses.Slices.PromoteFromWaitlist.Decider do
  use Datumo.StateChange

  alias Courses.Slices.PromoteFromWaitlist.PromoteStudent

  @impl true
  def query(%PromoteStudent{} = _command),
    do: raise(Datumo.NotWritten, "Promote from waitlist: query/1, the events this decision reads")

  @impl true
  def initial_state,
    do: raise(Datumo.NotWritten, "Promote from waitlist: initial_state/0")

  @impl true
  def apply_event(_state, %{"event_type" => "StudentPromoted"}),
    do: raise(Datumo.NotWritten, "Promote from waitlist: apply_event/2 for StudentPromoted")

  def apply_event(state, _event), do: state

  @impl true
  def execute(%PromoteStudent{} = _command, _state),
    do: raise(Datumo.NotWritten, "Promote from waitlist: execute/2, the decision")
end
