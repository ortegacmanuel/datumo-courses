defmodule Courses.Slices.JoinWaitlist.JoinWaitlist do
  use Datumo.Command

  embedded_schema do
    field :course_id, :string
    field :student_id, :string
  end
end
