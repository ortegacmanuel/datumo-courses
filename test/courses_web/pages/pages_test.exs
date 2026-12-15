defmodule CoursesWeb.PagesTest do
  # The pages over the model (datumo_live), as a person uses them.
  use CoursesWeb.ConnCase, async: false

  import Phoenix.LiveViewTest

  setup do
    previous = Application.get_env(:courses, CoursesWeb.Actor)
    Application.put_env(:courses, CoursesWeb.Actor, dev_actor: %{user: "ana"})
    on_exit(fn -> Application.put_env(:courses, CoursesWeb.Actor, previous || []) end)
  end

  test "a state change's form: the fields a person fills, done, then in the view", %{conn: conn} do
    {:ok, form, html} = live(conn, "/open-course")
    assert html =~ "Title"
    assert html =~ "Capacity"
    refute html =~ ~s(name="command[course_id]")

    assert form |> element("#command") |> render_change(%{command: %{title: ""}}) =~
             "can&#39;t be blank"

    html =
      form
      |> element("#command")
      |> render_submit(%{command: %{title: "Elixir 101", capacity: "2"}})

    assert html =~ "Done"

    {:ok, _view, html} = live(conn, "/course-catalogue")
    assert html =~ "Elixir 101"
    assert html =~ "/enroll-student?course_id="
  end

  test "a refusal in the model's words", %{conn: conn} do
    {:ok, form, _html} = live(conn, "/enroll-student?course_id=nope")

    html =
      form
      |> element("#command")
      |> render_submit(%{command: %{course_id: "nope", student_id: "ana"}})

    assert html =~ ~s(id="refusal")
    assert html =~ "No such course"
  end

  test "the view follows the store: no timers", %{conn: conn} do
    {:ok, view, html} = live(conn, "/course-catalogue")
    refute html =~ "Distributed systems"

    {:ok, _} =
      Courses.Model.execute(
        "Open course",
        %{"title" => "Distributed systems", "capacity" => 3},
        %{user: "ana"}
      )

    Process.sleep(150)
    assert render(view) =~ "Distributed systems"
  end

  test "nobody: the navigation is empty and the page says it's not allowed", %{conn: conn} do
    Application.put_env(:courses, CoursesWeb.Actor, dev_actor: nil)
    {:ok, _view, html} = live(conn, "/open-course")
    assert html =~ "You aren&#39;t allowed to do this."
    refute html =~ ~s(href="/enroll-student")
  end
end
