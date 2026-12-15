defmodule CoursesWeb.AccountBar do
  @moduledoc """
  The bar at the top of every page (the root layout): sign in, or sign
  out; in development (`:dev_routes`), who you are and the other
  development accounts a click away. Yours.
  """
  use Phoenix.Component

  attr :actor, :any, default: nil
  attr :dev_as, :string, default: nil

  def bar(assigns) do
    dev? = Application.get_env(:courses, :dev_routes, false)

    names =
      if dev?,
        do: Map.keys(CoursesWeb.DevSessionController.accounts()) ++ ["nobody"],
        else: []

    assigns = assign(assigns, dev?: dev?, names: names)

    ~H"""
    <div class={[
      "flex flex-wrap items-center gap-3 border-b border-line px-4 py-1.5 text-xs text-ink-soft",
      @dev? && "bg-warn-soft"
    ]}>
      <span :if={@dev?}>
        Development ·
        <strong class="text-ink">{@dev_as || (@actor && "signed in") || "nobody"}</strong>
      </span>
      <a
        :for={name <- @names}
        :if={name != (@dev_as || (!@actor && "nobody"))}
        href={"/dev/as/" <> name}
        class="underline hover:text-ink"
      >
        {name}
      </a>
      <span class="ml-auto">
        <.link :if={@actor} href="/sign-out" method="delete" class="underline hover:text-ink">
          Sign out
        </.link>
        <.link :if={!@actor} href="/sign-in" class="underline hover:text-ink">Sign in</.link>
      </span>
    </div>
    """
  end
end
