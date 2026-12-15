defmodule CoursesWeb.Pages.CourseCatalogue do
  @moduledoc """
  The page of «Course catalogue» (Courses.Model). Yours: its layout and anything
  special it shows. Its fields, columns, words and actions come from the
  model, so a change there needs no edit here. See `Datumo.Live.Page` for
  what it may override (`after_success/2`, `actions/2`).
  """
  use CoursesWeb, :live_view
  use Datumo.Live.Page, model: Courses.Model, slice: "Course catalogue"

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
