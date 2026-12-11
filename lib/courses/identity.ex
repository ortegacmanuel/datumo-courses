defmodule Courses.Identity do
  @moduledoc """
  Who is calling the model (`Datumo.Identity`). A starting point: replace it
  with the app's own actors and access.

  As it stands an actor is `%{user: name}`, and any actor may call any
  slice. A request over HTTP or MCP is the "api" user when it
  sends `Authorization: Bearer <token>` with the token in
  `config :courses, :api_token` (`COURSES_API_TOKEN` in production);
  otherwise it's no one, and reaches only the `:public` slices.
  Automations act as `:system`, which only code in the app can name.
  """
  @behaviour Datumo.Identity

  @impl true
  def allowed?(%{user: name}, _access) when is_binary(name), do: true
  def allowed?(_actor, _access), do: false

  @impl true
  def audit(%{user: name}), do: %{"user" => name}
  def audit(_actor), do: %{}

  @impl true
  def identify(conn) do
    token = Application.get_env(:courses, :api_token)

    with "Bearer " <> sent <- conn |> Plug.Conn.get_req_header("authorization") |> List.first(""),
         true <- is_binary(token) and Plug.Crypto.secure_compare(sent, token) do
      %{user: "api"}
    else
      _ -> nil
    end
  end
end
