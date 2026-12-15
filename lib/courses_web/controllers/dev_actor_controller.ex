defmodule CoursesWeb.DevActorController do
  @moduledoc """
  In development only (`:dev_routes`): act as one of the `dev_actors` in
  `config/dev.exs`, or as nobody, then start from the home.
  """
  use CoursesWeb, :controller

  def as(conn, %{"who" => who}) do
    conn
    |> put_session(:dev_as, who)
    |> redirect(to: ~p"/")
  end
end
