defmodule CoursesWeb.Actor do
  @moduledoc """
  Who is calling, for every page (`on_mount`): `socket.assigns.actor`, the
  actor the model's identity checks. Written by `mix datumo.live.install`;
  `actor/1` is yours to write: the actor of the browser session, as the
  app signs people in (with `datumo_auth`, its session actor).

  Until then, in development, every page acts as `config :courses,
  CoursesWeb.Actor, dev_actor: …` (in `config/dev.exs`), and nobody else is
  anyone: only `:public` slices answer.
  """
  import Phoenix.Component, only: [assign: 3]

  def on_mount(:default, _params, session, socket),
    do: {:cont, assign(socket, :actor, actor(session))}

  @doc "The actor of a browser session, or nil."
  def actor(_session) do
    Application.get_env(:courses, __MODULE__, [])[:dev_actor]
  end
end
