defmodule CoursesWeb.Actor do
  @moduledoc """
  Who is calling, for every page (`on_mount`): `socket.assigns.actor`, the
  actor the model's identity checks. Written by `mix datumo.live.install`;
  `actor/1` is yours to write: the actor of the browser session, as the
  app signs people in (with `datumo_auth`, its session actor).

  Until then, in development, a page acts as `config :courses,
  CoursesWeb.Actor, dev_actor: …` (in `config/dev.exs`), or as one of its
  `dev_actors` chosen at `/dev/as/<name>` (`/dev/as/nobody`: no one, who
  reaches only the `:public` slices). Elsewhere nobody is anyone yet.
  """
  import Phoenix.Component, only: [assign: 3]

  def on_mount(:default, _params, session, socket),
    do: {:cont, assign(socket, :actor, actor(session))}

  @doc "The actor of a browser session, or nil."
  def actor(session) do
    config = Application.get_env(:courses, __MODULE__, [])

    case session["dev_as"] do
      nil -> config[:dev_actor]
      who -> (config[:dev_actors] || %{})[who]
    end
  end

  @doc "Who you may act as in development, and who you are: `{names, name}`."
  def dev_actors(actor) do
    actors = Application.get_env(:courses, __MODULE__, [])[:dev_actors] || %{}
    current = Enum.find_value(actors, "nobody", fn {name, a} -> a == actor && name end)
    {Map.keys(actors) ++ ["nobody"], current}
  end
end
