defmodule Courses.Slices.PromoteFromWaitlist.PromoteStudent do
  use Datumo.Command

  embedded_schema do
    field :course_id, :string
    field :student_id, :string
  end
end
