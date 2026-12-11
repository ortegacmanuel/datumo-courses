defmodule Courses.Slices.JoinWaitlist.Decider do
  use Datumo.StateChange

  alias Courses.Slices.JoinWaitlist.JoinWaitlist

  @impl true
  def query(%JoinWaitlist{} = _command),
    do: raise(Datumo.NotWritten, "Join waitlist: query/1, the events this decision reads")

  @impl true
  def initial_state,
    do: raise(Datumo.NotWritten, "Join waitlist: initial_state/0")

  @impl true
  def apply_event(_state, %{"event_type" => "StudentWaitlisted"}),
    do: raise(Datumo.NotWritten, "Join waitlist: apply_event/2 for StudentWaitlisted")

  def apply_event(state, _event), do: state

  @impl true
  def execute(%JoinWaitlist{} = _command, _state),
    do: raise(Datumo.NotWritten, "Join waitlist: execute/2, the decision")
end
