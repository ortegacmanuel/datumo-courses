defmodule Courses.Slices.MyCourses.ReadModel do
  @behaviour Datumo.StateView

  @impl true
  def query(_args),
    do:
      Datumo.Query.types([
        "CourseOpened",
        "StudentEnrolled",
        "StudentLeftCourse",
        "StudentPromoted",
        "StudentWaitlisted"
      ])

  # Titles by course, and each student's place in each course.
  @impl true
  def initial_state, do: %{titles: %{}, places: %{}}

  @impl true
  def apply_event(state, %{"event_type" => "CourseOpened", "event_data" => d}),
    do: put_in(state, [:titles, d["course_id"]], d["title"])

  def apply_event(state, %{"event_type" => type, "event_data" => d})
      when type in ["StudentEnrolled", "StudentPromoted", "StudentWaitlisted"] do
    status = if type == "StudentWaitlisted", do: "waitlisted", else: "enrolled"
    put_in(state, [:places, {d["student_id"], d["course_id"]}], status)
  end

  def apply_event(state, %{"event_type" => "StudentLeftCourse", "event_data" => d}),
    do: %{state | places: Map.delete(state.places, {d["student_id"], d["course_id"]})}

  def apply_event(state, _event), do: state

  # The student's courses, by title.
  @impl true
  def project(state, %{student_id: student}) do
    for {{^student, course}, status} <- state.places do
      %{course_id: course, title: state.titles[course], status: status}
    end
    |> Enum.sort_by(& &1.title)
  end

  def project(_state, _args), do: []

  # A caller's query params; whoever asks, though, gets their own (scope/1).
  @impl true
  def args(%{"student_id" => student}), do: %{student_id: student}
  def args(_params), do: nil

  # Whoever asks, their own courses.
  @impl true
  def scope(%{account_id: student}), do: %{student_id: student}
  def scope(_actor), do: %{student_id: nil}
end
