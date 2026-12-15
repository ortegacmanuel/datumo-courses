defmodule CoursesWeb.DevSessionController do
  @moduledoc """
  In development only (`:dev_routes`): `/dev/as/<name>` signs in as one of
  the accounts in `config :courses, CoursesWeb.DevSessionController, accounts:`
  (`config/dev.exs`), real accounts of the app's model, registered and
  given their roles the first time; `/dev/as/nobody` signs out.
  """
  use CoursesWeb, :controller

  @model Courses.Model

  def as(conn, %{"who" => "nobody"}) do
    conn |> Datumo.Auth.Plug.sign_out() |> delete_session("dev_as") |> redirect(to: ~p"/")
  end

  def as(conn, %{"who" => who}) do
    case accounts()[who] do
      nil ->
        conn |> put_flash(:error, "No development account #{who}.") |> redirect(to: ~p"/")

      account ->
        ensure(account)

        case Datumo.Auth.Plug.sign_in(conn, account[:email], account[:password]) do
          {:ok, conn} ->
            conn |> put_session("dev_as", who) |> redirect(to: ~p"/")

          {:error, reason} ->
            conn
            |> put_flash(:error, "#{who} can't sign in: #{inspect(reason)}")
            |> redirect(to: ~p"/")
        end
    end
  end

  @doc "The development accounts, by name."
  def accounts, do: Application.get_env(:courses, __MODULE__, [])[:accounts] || %{}

  # Registered the first time (refused after: it exists), and its roles
  # granted each time, so a role added in the config is there next time.
  defp ensure(account) do
    @model.execute(
      "datumo.auth/Register account",
      %{email: account[:email], password: account[:password]},
      :system
    )

    for role <- account[:roles] || [] do
      @model.execute(
        "datumo.auth/Grant role",
        %{email: account[:email], role: to_string(role)},
        :system
      )
    end
  end
end
