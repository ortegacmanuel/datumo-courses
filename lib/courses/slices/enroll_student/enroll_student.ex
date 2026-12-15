defmodule Courses.Slices.EnrollStudent.EnrollStudent do
  use Datumo.Command, generated: [:student_id]

  embedded_schema do
    field :course_id, :string
    field :student_id, :string
  end

  # The fields the server fills, whoever calls (`Datumo.Entry`): a student
  # acts for themselves.
  def generated(%{account_id: student}), do: %{student_id: student}
  def generated(_actor), do: %{}
end
