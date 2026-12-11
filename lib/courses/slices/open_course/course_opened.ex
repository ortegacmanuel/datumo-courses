defmodule Courses.Slices.OpenCourse.CourseOpened do
  @derive {Datumo.Event, type: "CourseOpened", tags: [:course_id]}
  defstruct [:course_id, :title, :capacity]
end
