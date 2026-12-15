defmodule CoursesWeb.Actor do
  @moduledoc """
  Who is calling, for every page (`on_mount`): `socket.assigns.actor`, the
  account signed in on this browser (datumo_auth's session actor,
  `%{account_id:, roles:}`), or nil for nobody, who reaches only the
  `:public` slices. Written by `mix datumo.live.install --auth`; yours.

  `dev_as` is the development account the bar at the top signed in as
  (CoursesWeb.DevSessionController), nil otherwise.
  """
  import Phoenix.Component, only: [assign: 3]

  def on_mount(:default, _params, session, socket) do
    {:cont,
     socket
     |> assign(:actor, actor(session))
     |> assign(:dev_as, session["dev_as"])}
  end

  @doc "The actor of a browser session, or nil."
  def actor(session), do: Datumo.Auth.Identity.from_session(session["auth_token"])
end
