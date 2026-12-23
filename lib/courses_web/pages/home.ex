defmodule CoursesWeb.Pages.Home do
  @moduledoc """
  Where each actor starts, and where it comes back to after a choice:
  the state of things as it sees it (a section per view, each with the
  choices its rows open) and what it may start (the header's buttons).
  Nobody signed in: the app's landing (the `:public` slices).

  What's on it is where the model says the actor starts (`Model.menu/2`):
  its own views first ("My courses"), then everyone's ("Course
  catalogue"). To show fewer of them, say so per actor in config:

      config :courses, Datumo.Live.Home,
        homes: [admin: [views: ["…"], actions: ["…"]]]
  """
  use CoursesWeb, :live_view

  use Datumo.Live.Home,
    model: Courses.Model,
    values: [status: [enrolled: "Enrolled", waitlisted: "On the waitlist"]]

  import CoursesWeb.ModelComponents

  @impl true
  def render(assigns) do
    ~H"""
    <.shell flash={@flash} datumo={@datumo}>
      <:actions>
        <CoursesWeb.UI.button :for={a <- @datumo.actions} navigate={Datumo.Live.link(a, %{})}>
          {a.label}
        </CoursesWeb.UI.button>
        <span
          :for={a <- @datumo.refused}
          title={a.says}
          aria-disabled="true"
          class="inline-flex cursor-not-allowed items-center rounded-field border border-line px-4 py-2 text-sm font-semibold text-ink-faint"
        >
          {a.label}
        </span>
      </:actions>
      <div class="space-y-8">
        <CoursesWeb.UI.empty
          :if={@datumo.sections == [] and @datumo.actions == []}
          title={@datumo.nothing}
        />
        <section :for={s <- @datumo.sections} id={"section-" <> Datumo.Live.slug(s.title)}>
          <div class="mb-3 flex items-baseline justify-between gap-4">
            <h2 class="text-lg font-semibold">{s.label}</h2>
            <.link navigate={s.path} class="text-sm text-brand-deep hover:underline">
              {@datumo.open}
            </.link>
          </div>
          <.view datumo={s} />
        </section>
      </div>
    </.shell>
    """
  end
end
