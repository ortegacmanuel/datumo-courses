defmodule CoursesWeb.AccountController do
  @moduledoc """
  A person's account, beside signing in (`CoursesWeb.SessionController`):
  signing up.
  Through datumo_auth's slices; yours: where a person goes after, and
  the words.
  """
  use CoursesWeb, :controller

  alias Datumo.Auth.Plug, as: Auth

  @model Courses.Model

  @doc false
  # The slices these pages serve (`mix datumo.live.check` counts them).
  def __datumo_live_slices__,
    do: %{model: @model, slices: ["datumo.auth/Register account"]}

  ## Signing up: anyone registers an account, then is signed in.

  def sign_up(conn, _params),
    do: render(conn, :sign_up, form: form(%{"email" => ""}, :account), error: nil)

  def register(conn, %{"account" => %{"email" => email, "password" => password}}) do
    with {:ok, _} <-
           @model.execute(
             "datumo.auth/Register account",
             %{email: email, password: password},
             conn.assigns[:datumo_auth]
           ),
         {:ok, conn} <- Auth.sign_in(conn, email, password) do
      conn |> delete_session("dev_as") |> redirect(to: ~p"/")
    else
      {:error, reason} ->
        conn
        |> put_status(422)
        |> render(:sign_up,
          form: form(%{"email" => email}, :account),
          error: say("Register account", reason)
        )
    end
  end

  # A refusal or a form's errors, in the model's words.
  defp say(title, %Ecto.Changeset{} = changeset) do
    @model
    |> Datumo.Live.errors("datumo.auth/" <> title, changeset)
    |> Map.values()
    |> List.flatten()
    |> Enum.join(" ")
  end

  defp say(title, reason), do: Datumo.Live.message(@model, "datumo.auth/" <> title, reason)

  defp form(params, as), do: Phoenix.Component.to_form(params, as: as)
end
