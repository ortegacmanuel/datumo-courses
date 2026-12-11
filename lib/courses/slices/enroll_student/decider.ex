defmodule Courses.Slices.EnrollStudent.Decider do
  use Datumo.StateChange

  import Datumo.Query

  alias Courses.Slices.EnrollStudent.{EnrollStudent, StudentEnrolled}

  @limit 3
  @seat ["StudentEnrolled", "StudentPromoted", "StudentLeftCourse"]

  # Two things decide, read together: the course (its seats, who holds one)
  # and the student (how many courses they take). No aggregate holds both.
  @impl true
  def query(%EnrollStudent{course_id: course, student_id: student}) do
    join([
      types(["CourseOpened" | @seat]) |> tags(["course:#{course}"]),
      types(@seat) |> tags(["student:#{student}"])
    ])
  end

  @impl true
  def initial_state, do: %{capacity: nil, seats: MapSet.new()}

  @impl true
  def apply_event(state, %{"event_type" => "CourseOpened", "event_data" => d}),
    do: %{state | capacity: d["capacity"]}

  def apply_event(state, %{"event_type" => type, "event_data" => d})
      when type in ["StudentEnrolled", "StudentPromoted"],
      do: %{state | seats: MapSet.put(state.seats, {d["course_id"], d["student_id"]})}

  def apply_event(state, %{"event_type" => "StudentLeftCourse", "event_data" => d}),
    do: %{state | seats: MapSet.delete(state.seats, {d["course_id"], d["student_id"]})}

  def apply_event(state, _event), do: state

  @impl true
  def execute(%EnrollStudent{course_id: course, student_id: student}, state) do
    seated = Enum.count(state.seats, fn {c, _} -> c == course end)
    taking = Enum.count(state.seats, fn {_, s} -> s == student end)

    cond do
      state.capacity == nil -> {:error, :no_such_course}
      MapSet.member?(state.seats, {course, student}) -> {:error, :already_enrolled}
      seated >= state.capacity -> {:error, :course_full}
      taking >= @limit -> {:error, :too_many_courses}
      true -> {:ok, [%StudentEnrolled{course_id: course, student_id: student}]}
    end
  end
end
