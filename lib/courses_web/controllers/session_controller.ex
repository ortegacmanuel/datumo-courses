defmodule CoursesWeb.SessionController do
  @moduledoc """
  Signing in and out (datumo_auth's `Datumo.Auth.Plug`). Yours: where a
  person goes after, and the words.
  """
  use CoursesWeb, :controller

  def new(conn, _params), do: render(conn, :new, form: form(""), error: nil)

  def create(conn, %{"session" => %{"email" => email, "password" => password}}) do
    case Datumo.Auth.Plug.sign_in(conn, email, password) do
      {:ok, conn} ->
        conn |> delete_session("dev_as") |> redirect(to: ~p"/")

      {:error, {:throttled, seconds}} ->
        conn
        |> put_status(429)
        |> render(:new, form: form(email), error: "Too many tries: wait #{seconds} seconds.")

      {:error, _} ->
        conn
        |> put_status(401)
        |> render(:new,
          form: form(email),
          error: "That email and password don't match an account."
        )
    end
  end

  defp form(email), do: Phoenix.Component.to_form(%{"email" => email}, as: :session)

  def delete(conn, _params) do
    conn
    |> Datumo.Auth.Plug.sign_out()
    |> delete_session("dev_as")
    |> redirect(to: ~p"/")
  end
end
