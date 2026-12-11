defmodule Courses.Slices.SeatsToFill.ReadModel do
  @behaviour Datumo.StateView

  import Courses.Slices.SeatsToFill.Courses, only: [update: 3]

  # Not scoped by tag: its reader is the waitlist promoter, for every course.
  @impl true
  def query(_args),
    do:
      Datumo.Query.types([
        "CourseOpened",
        "StudentEnrolled",
        "StudentLeftCourse",
        "StudentWaitlisted",
        "StudentPromoted"
      ])

  @impl true
  def initial_state, do: %{}

  @impl true
  def apply_event(state, %{"event_type" => "CourseOpened", "event_data" => d}),
    do: Map.put(state, d["course_id"], %{capacity: d["capacity"], seated: 0, waiting: []})

  def apply_event(state, %{"event_type" => "StudentEnrolled", "event_data" => d}),
    do: update(state, d, &%{&1 | seated: &1.seated + 1})

  def apply_event(state, %{"event_type" => "StudentLeftCourse", "event_data" => d}),
    do: update(state, d, &%{&1 | seated: &1.seated - 1})

  def apply_event(state, %{"event_type" => "StudentWaitlisted", "event_data" => d}),
    do: update(state, d, &%{&1 | waiting: &1.waiting ++ [d["student_id"]]})

  def apply_event(state, %{"event_type" => "StudentPromoted", "event_data" => d}),
    do:
      update(
        state,
        d,
        &%{&1 | seated: &1.seated + 1, waiting: List.delete(&1.waiting, d["student_id"])}
      )

  def apply_event(state, _event), do: state

  # One row per course with a free seat and someone waiting: the first in line.
  @impl true
  def project(state, _args) do
    for {course, %{waiting: [first | _]} = c} <- Enum.sort(state),
        c.seated < c.capacity,
        do: %{course_id: course, student_id: first}
  end
end
