defmodule Courses.Slices.SeatsToFill.Courses do
  # The view's state: course id → its capacity, seats taken and waiting line.

  def update(state, %{"course_id" => course}, fun),
    do: Map.update(state, course, nil, &(&1 && fun.(&1)))
end
