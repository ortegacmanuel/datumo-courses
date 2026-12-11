defmodule Courses.Slices.OpenCourse.OpenCourse do
  use Datumo.Command, generated: [:course_id]

  embedded_schema do
    field :course_id, :string
    field :title, :string
    field :capacity, :integer
  end

  # The fields the server fills, whoever calls (`Datumo.Entry`).
  def generated(_actor),
    do: raise(Datumo.NotWritten, "OpenCourse: generated/1, course_id")
end
