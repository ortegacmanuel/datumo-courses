defmodule Courses.Slices.SeatsToFill.ReadModel do
  @behaviour Datumo.StateView

  @impl true
  def query(_args),
    do: raise(Datumo.NotWritten, "Seats to fill: query/1, the events this view reads")

  @impl true
  def initial_state,
    do: raise(Datumo.NotWritten, "Seats to fill: initial_state/0")

  @impl true
  def apply_event(_state, %{"event_type" => "CourseOpened"}),
    do: raise(Datumo.NotWritten, "Seats to fill: apply_event/2 for CourseOpened")

  def apply_event(_state, %{"event_type" => "StudentEnrolled"}),
    do: raise(Datumo.NotWritten, "Seats to fill: apply_event/2 for StudentEnrolled")

  def apply_event(_state, %{"event_type" => "StudentLeftCourse"}),
    do: raise(Datumo.NotWritten, "Seats to fill: apply_event/2 for StudentLeftCourse")

  def apply_event(_state, %{"event_type" => "StudentWaitlisted"}),
    do: raise(Datumo.NotWritten, "Seats to fill: apply_event/2 for StudentWaitlisted")

  def apply_event(_state, %{"event_type" => "StudentPromoted"}),
    do: raise(Datumo.NotWritten, "Seats to fill: apply_event/2 for StudentPromoted")

  def apply_event(state, _event), do: state
end
