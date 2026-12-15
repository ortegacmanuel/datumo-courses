defmodule CoursesWeb.SessionHTML do
  @moduledoc "The sign-in page. Yours."
  use CoursesWeb, :html

  alias CoursesWeb.UI

  def new(assigns) do
    ~H"""
    <main class="mx-auto max-w-sm px-4 py-16">
      <UI.header title="Sign in" />
      <UI.notice :if={@error} tone={:alert} id="sign-in-error">{@error}</UI.notice>
      <UI.card>
        <.form for={@form} action={~p"/sign-in"} id="sign-in">
          <UI.field
            field={@form[:email]}
            label="Email"
            input="email"
            required
            autocomplete="username"
          />
          <UI.field
            field={@form[:password]}
            label="Password"
            input="password"
            required
            autocomplete="current-password"
          />
          <UI.button type="submit">Sign in</UI.button>
        </.form>
      </UI.card>
    </main>
    """
  end
end
