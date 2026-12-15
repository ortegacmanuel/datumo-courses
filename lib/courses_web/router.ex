defmodule CoursesWeb.Router do
  use CoursesWeb, :router

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug Datumo.Auth.Plug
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

    # get "/", PageController, :home (the home is datumo_live's: Pages.Home)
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

  # The model's pages (datumo_live): who is calling comes from CoursesWeb.Actor.
  scope "/", CoursesWeb do
    pipe_through :browser

    live_session :datumo_live, on_mount: CoursesWeb.Actor do
      live "/open-course", Pages.OpenCourse
      live "/enroll-student", Pages.EnrollStudent
      live "/leave-course", Pages.LeaveCourse
      live "/join-waitlist", Pages.JoinWaitlist
      live "/course-catalogue", Pages.CourseCatalogue
      live "/", Pages.Home
      live "/my-courses", Pages.MyCourses
      # datumo_live pages: mix datumo.live.gen.page adds them here.
    end
  end

  # Signing in and out (datumo_auth): CoursesWeb.SessionController.
  scope "/", CoursesWeb do
    pipe_through :browser

    get "/sign-in", SessionController, :new
    post "/sign-in", SessionController, :create
    delete "/sign-out", SessionController, :delete
  end

  # In development, sign in as an account of config/dev.exs: /dev/as/<name>.
  if Application.compile_env(:courses, :dev_routes) do
    scope "/dev", CoursesWeb do
      pipe_through :browser

      get "/as/:who", DevSessionController, :as
    end
  end

  # A person's account (datumo_auth): CoursesWeb.AccountController.
  scope "/", CoursesWeb do
    pipe_through :browser

    get "/sign-up", AccountController, :sign_up
    post "/sign-up", AccountController, :register
  end
end
