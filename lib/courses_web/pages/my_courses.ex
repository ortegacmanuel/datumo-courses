defmodule CoursesWeb.Pages.MyCourses do
  @moduledoc """
  The page of «My courses» (Courses.Model). Yours: its layout and anything
  special it shows. Its fields, columns, words and actions come from the
  model, so a change there needs no edit here. See `Datumo.Live.Page` for
  what it may override (`after_success/2`, `actions/2`).
  """
  use CoursesWeb, :live_view
  use Datumo.Live.Page, model: Courses.Model, slice: "My courses"

  import CoursesWeb.ModelComponents

  @impl true
  def render(assigns) do
    ~H"""
    <.shell flash={@flash} datumo={@datumo}>
      <.view datumo={@datumo} />
    </.shell>
    """
  end
end
