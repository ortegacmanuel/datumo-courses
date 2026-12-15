defmodule Courses.Slices.CourseCatalogue.ReadModel do
  @behaviour Datumo.StateView

  @impl true
  def query(_args),
    do:
      Datumo.Query.types([
        "CourseOpened",
        "StudentEnrolled",
        "StudentLeftCourse",
        "StudentPromoted"
      ])

  @impl true
  def initial_state, do: %{}

  @impl true
  def apply_event(state, %{"event_type" => "CourseOpened", "event_data" => d}),
    do:
      Map.put(state, d["course_id"], %{
        course_id: d["course_id"],
        title: d["title"],
        capacity: d["capacity"],
        seated: 0
      })

  def apply_event(state, %{"event_type" => type, "event_data" => %{"course_id" => course}})
      when type in ["StudentEnrolled", "StudentLeftCourse", "StudentPromoted"] and
             is_map_key(state, course) do
    by = if type == "StudentLeftCourse", do: -1, else: 1
    update_in(state, [course, :seated], &(&1 + by))
  end

  def apply_event(state, _event), do: state

  # Every course, by title, and what a student does next with it: enroll,
  # or join the waitlist once every seat is taken.
  @impl true
  def project(state, _args) do
    state
    |> Map.values()
    |> Enum.sort_by(& &1.title)
    |> Enum.map(fn course ->
      step = if course.seated < course.capacity, do: "Enroll student", else: "Join waitlist"
      Map.put(course, :next_step, step)
    end)
  end
end
