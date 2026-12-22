defmodule CoursesWeb.Pages.JoinTheWaitlist do
  @moduledoc """
  The screen «Join the waitlist» (Courses.Model). Yours: its layout and anything
  special it shows. Its fields, columns, words and actions come from the
  model, so a change there needs no edit here. See `Datumo.Live.Page` for
  what it may override.
  """
  use CoursesWeb, :live_view
  use Datumo.Live.Page, model: Courses.Model, screen: "Join the waitlist"

  import CoursesWeb.ModelComponents

  @impl true
  def render(assigns) do
    ~H"""
    <.shell flash={@flash} datumo={@datumo}>
      <.screen datumo={@datumo} />
    </.shell>
    """
  end
end
