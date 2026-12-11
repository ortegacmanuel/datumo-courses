defmodule Courses.Slices.EnrollStudent.Decider do
  use Datumo.StateChange

  import Datumo.Query

  alias Courses.Slices.EnrollStudent.{EnrollStudent, StudentEnrolled}

  @limit 3

  # Two things decide, read together: the course (its seats, who's in it)
  # and the student (how many courses they take). No aggregate holds both.
  @impl true
  def query(%EnrollStudent{course_id: course, student_id: student}) do
    join([
      types(["CourseOpened", "StudentEnrolled"]) |> tags(["course:#{course}"]),
      types(["StudentEnrolled"]) |> tags(["student:#{student}"])
    ])
  end

  @impl true
  def initial_state, do: %{capacity: nil, in_course: MapSet.new(), courses: %{}}

  @impl true
  def apply_event(state, %{"event_type" => "CourseOpened", "event_data" => d}),
    do: %{state | capacity: d["capacity"]}

  def apply_event(state, %{"event_type" => "StudentEnrolled", "event_data" => d}) do
    %{
      state
      | in_course: MapSet.put(state.in_course, {d["course_id"], d["student_id"]}),
        courses:
          Map.update(
            state.courses,
            d["student_id"],
            MapSet.new([d["course_id"]]),
            &MapSet.put(&1, d["course_id"])
          )
    }
  end

  def apply_event(state, _event), do: state

  @impl true
  def execute(%EnrollStudent{} = c, state) do
    seated = Enum.count(state.in_course, fn {course, _} -> course == c.course_id end)
    taking = state.courses |> Map.get(c.student_id, MapSet.new()) |> MapSet.size()

    cond do
      state.capacity == nil -> {:error, :no_such_course}
      MapSet.member?(state.in_course, {c.course_id, c.student_id}) -> {:error, :already_enrolled}
      seated >= state.capacity -> {:error, :course_full}
      taking >= @limit -> {:error, :too_many_courses}
      true -> {:ok, [%StudentEnrolled{course_id: c.course_id, student_id: c.student_id}]}
    end
  end
end
