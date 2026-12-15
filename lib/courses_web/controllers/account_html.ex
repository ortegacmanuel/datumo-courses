defmodule CoursesWeb.AccountHTML do
  @moduledoc "The account pages. Yours."
  use CoursesWeb, :html

  alias CoursesWeb.UI

  def sign_up(assigns) do
    ~H"""
    <main class="mx-auto max-w-sm px-4 py-16">
      <UI.header title="Create an account" />
      <UI.notice :if={@error} tone={:alert} id="sign-up-error">{@error}</UI.notice>
      <UI.card>
        <.form for={@form} action={~p"/sign-up"} id="sign-up">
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
            autocomplete="new-password"
          />
          <UI.button type="submit">Create the account</UI.button>
        </.form>
      </UI.card>
      <p class="mt-4 text-sm text-ink-soft">
        Have one? <.link href={~p"/sign-in"} class="underline">Sign in</.link>
      </p>
    </main>
    """
  end
end
