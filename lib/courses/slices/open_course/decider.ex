defmodule Courses.Slices.OpenCourse.Decider do
  use Datumo.StateChange

  alias Courses.Slices.OpenCourse.{CourseOpened, OpenCourse}

  @impl true
  def query(%OpenCourse{course_id: id}),
    do: Datumo.Query.types(["CourseOpened"]) |> Datumo.Query.tags(["course:#{id}"])

  @impl true
  def initial_state, do: :none

  @impl true
  def apply_event(_state, %{"event_type" => "CourseOpened"}), do: :opened

  def apply_event(state, _event), do: state

  @impl true
  def execute(%OpenCourse{capacity: capacity}, _state) when capacity < 1, do: {:error, :no_seats}

  def execute(%OpenCourse{} = c, _state),
    do: {:ok, [%CourseOpened{course_id: c.course_id, title: c.title, capacity: c.capacity}]}
end
