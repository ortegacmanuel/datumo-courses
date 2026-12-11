defmodule CoursesWeb.Router do
  use CoursesWeb, :router

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, html: {CoursesWeb.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
  end

  pipeline :api do
    plug :accepts, ["json"]
  end

  scope "/", CoursesWeb do
    pipe_through :browser

    get "/", PageController, :home
  end

  # Other scopes may use custom stacks.
  # scope "/api", CoursesWeb do
  #   pipe_through :api
  # end

  # The model as JSON, checked as any caller is (`Courses.Identity`).
  scope "/" do
    pipe_through :api

    forward "/api", Datumo.Web,
      model: Courses.Model,
      openapi: [security_schemes: %{"bearer" => %{"type" => "http", "scheme" => "bearer"}}],
      # A page to try the API (/api/docs), in development.
      docs: Application.compile_env(:courses, :dev_routes, false)
  end

  # The model as MCP tools (`Datumo.MCP`), checked the same way.
  forward "/mcp", Datumo.MCP.Plug, model: Courses.Model
end
