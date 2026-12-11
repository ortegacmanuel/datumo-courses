defmodule Courses.Slices.OpenCourse.Scenarios do
  use Datumo.Model.Scenarios, slice: "Open course"

  alias Courses.Slices.OpenCourse.{CourseOpened, OpenCourse}

  scenario "A course opens with its seats" do
    given []
    decide %OpenCourse{course_id: "c1", title: "Elixir 101", capacity: 2}
    expect {:ok, [%CourseOpened{course_id: "c1", title: "Elixir 101", capacity: 2}]}
  end

  scenario "A course needs at least one seat" do
    given []
    decide %OpenCourse{course_id: "c1", title: "Elixir 101", capacity: 0}
    expect {:error, :no_seats}
  end
end
