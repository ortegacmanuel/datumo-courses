defmodule CoursesWeb.PageController do
  use CoursesWeb, :controller

  def home(conn, _params) do
    render(conn, :home)
  end
end
