defmodule Courses.Identity do
  @moduledoc """
  Who is calling the model (`Datumo.Identity`). A starting point: replace it
  with the app's own actors and access.

  An actor is `%{user: name, roles: [role]}`: it may call the slices whose
  `access` is one of its roles (`:admin`, `:student`), and anyone may call
  the `:public` ones. A request over HTTP or MCP is the "api" user, with
  every role, when it sends `Authorization: Bearer <token>` with the token
  in `config :courses, :api_token` (`COURSES_API_TOKEN` in production);
  otherwise it's no one, and reaches only the `:public` slices.
  Automations act as `:system`, which only code in the app can name.
  """
  @behaviour Datumo.Identity

  @impl true
  def allowed?(%{user: name, roles: roles}, access) when is_binary(name),
    do: access in roles

  def allowed?(_actor, _access), do: false

  @impl true
  def audit(%{user: name}), do: %{"user" => name}
  def audit(_actor), do: %{}

  @impl true
  def identify(conn) do
    token = Application.get_env(:courses, :api_token)

    with "Bearer " <> sent <- conn |> Plug.Conn.get_req_header("authorization") |> List.first(""),
         true <- is_binary(token) and Plug.Crypto.secure_compare(sent, token) do
      %{user: "api", roles: [:admin, :student]}
    else
      _ -> nil
    end
  end
end
