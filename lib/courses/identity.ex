defmodule Courses.Identity do
  @moduledoc """
  Who is calling the model (`Datumo.Identity`): the accounts of datumo_auth.

  An actor is an account, `%{account_id:, roles:}` (`Datumo.Auth.Identity`):
  it may call the slices whose `access` is one of its roles, `:signed_in`
  ones, and the `:public` ones, which anyone may. Every account is a
  student: whoever signs up may take courses, with no role to grant
  first; `:admin` is a role an administrator grants.
  A browser is signed in with a session; a request over HTTP or MCP sends an
  account's API key (`Authorization: Bearer <key>`), or the shared token in
  `config :courses, :api_token` (`COURSES_API_TOKEN` in production), which
  is the "api" account with every role. Automations act as `:system`, which
  only code in the app can name.
  """
  @behaviour Datumo.Identity

  @impl true
  def allowed?(%{account_id: id}, :student) when is_binary(id), do: true
  def allowed?(actor, access), do: Datumo.Auth.Identity.allowed?(actor, access)

  @impl true
  defdelegate audit(actor), to: Datumo.Auth.Identity

  @impl true
  def identify(conn) do
    token = Application.get_env(:courses, :api_token)

    with "Bearer " <> sent <- conn |> Plug.Conn.get_req_header("authorization") |> List.first(""),
         true <- is_binary(token) and Plug.Crypto.secure_compare(sent, token) do
      %{account_id: "api", roles: ["admin", "student"]}
    else
      _ -> Datumo.Auth.Identity.identify(conn)
    end
  end
end
