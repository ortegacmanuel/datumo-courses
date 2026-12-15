defmodule CoursesWeb.Pages.EnrollStudent do
  @moduledoc """
  The page of «Enroll student» (Courses.Model). Yours: its layout and anything
  special it shows. Its fields, columns, words and actions come from the
  model, so a change there needs no edit here. See `Datumo.Live.Page` for
  what it may override (`after_success/2`, `actions/2`).
  """
  use CoursesWeb, :live_view
  use Datumo.Live.Page, model: Courses.Model, slice: "Enroll student"

  import CoursesWeb.ModelComponents

  @impl true
  def render(assigns) do
    ~H"""
    <.shell flash={@flash} datumo={@datumo}>
      <.command_form datumo={@datumo} form={@form} />
    </.shell>
    """
  end
end
