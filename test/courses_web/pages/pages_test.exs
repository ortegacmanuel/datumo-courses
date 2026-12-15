defmodule CoursesWeb.PagesTest do
  # The pages over the model (datumo_live), as a person uses them.
  use CoursesWeb.ConnCase, async: false

  import Phoenix.LiveViewTest

  @admin %{user: "alex", roles: [:admin]}
  @ana %{user: "ana", roles: [:student]}

  setup do
    previous = Application.get_env(:courses, CoursesWeb.Actor)
    on_exit(fn -> Application.put_env(:courses, CoursesWeb.Actor, previous || []) end)
    as(@ana)
  end

  defp as(actor), do: Application.put_env(:courses, CoursesWeb.Actor, dev_actor: actor)

  defp open_course(title, capacity) do
    {:ok, [%{course_id: id}]} =
      Courses.Model.execute("Open course", %{"title" => title, "capacity" => capacity}, @admin)

    id
  end

  test "a state change's form: the fields a person fills, done, then in the view", %{conn: conn} do
    as(@admin)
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

    as(@ana)
    {:ok, _view, html} = live(conn, "/course-catalogue")
    assert html =~ "Elixir 101"
    assert html =~ "/enroll-student?course_id="
  end

  test "a student acts for themselves: no student field to fill", %{conn: conn} do
    {:ok, _form, html} = live(conn, "/enroll-student")
    assert html =~ ~s(name="command[course_id]")
    refute html =~ ~s(name="command[student_id]")
  end

  test "a refusal in the model's words", %{conn: conn} do
    {:ok, form, _html} = live(conn, "/enroll-student?course_id=nope")
    html = form |> element("#command") |> render_submit(%{command: %{course_id: "nope"}})
    assert html =~ ~s(id="refusal")
    assert html =~ "There&#39;s no such course."
  end

  test "the view follows the store: no timers", %{conn: conn} do
    {:ok, view, html} = live(conn, "/course-catalogue")
    refute html =~ "Distributed systems"
    open_course("Distributed systems", 3)
    Process.sleep(150)
    assert render(view) =~ "Distributed systems"
  end

  test "a role sees only its own: a student can't open a course", %{conn: conn} do
    {:ok, _view, html} = live(conn, "/open-course")
    assert html =~ "You aren&#39;t allowed to do this."
    refute html =~ ~s(href="/open-course")
  end

  describe "the home" do
    test "nobody signed in: the landing, the public catalogue and no choices", %{conn: conn} do
      open_course("Elixir 101", 2)
      as(nil)
      {:ok, _view, html} = live(conn, "/")
      assert html =~ ~s(id="section-course-catalogue")
      assert html =~ "Elixir 101"
      refute html =~ "/enroll-student"
      refute html =~ "/open-course"
      refute html =~ "My courses"
    end

    test "an admin starts from opening a course", %{conn: conn} do
      as(@admin)
      {:ok, _view, html} = live(conn, "/")
      assert html =~ ~s(href="/open-course?return_to=%2F")
      assert html =~ ~s(id="section-course-catalogue")
      refute html =~ ~s(id="section-my-courses")
    end

    test "both a student and an admin: the student's home first, the admin's a link away",
         %{conn: conn} do
      as(%{user: "dee", roles: [:student, :admin]})
      {:ok, _view, html} = live(conn, "/")
      assert html =~ ~s(id="section-my-courses")
      refute html =~ ~s(href="/open-course?return_to)
      assert html =~ ~s(href="/?as=admin")
      assert html =~ "Administrator"

      {:ok, _view, html} = live(conn, "/?as=admin")
      assert html =~ ~s(href="/open-course?return_to=%2F%3Fas%3Dadmin")
      refute html =~ ~s(id="section-my-courses")
    end

    test "a student chooses, and comes back to the home changed", %{conn: conn} do
      id = open_course("Elixir 101", 2)
      {:ok, home, html} = live(conn, "/")
      assert html =~ ~s(id="section-my-courses")
      refute home |> element("#section-my-courses") |> render() =~ "Elixir 101"

      enroll = "/enroll-student?" <> URI.encode_query(course_id: id, return_to: "/")
      assert html =~ Phoenix.HTML.html_escape(enroll) |> Phoenix.HTML.safe_to_string()

      {:ok, form, _html} = live(conn, enroll)

      {:ok, home, html} =
        form
        |> element("#command")
        |> render_submit(%{command: %{course_id: id}})
        |> follow_redirect(conn, "/")

      assert html =~ "Done"
      mine = home |> element("#section-my-courses") |> render()
      assert mine =~ "Elixir 101"
      assert mine =~ "Enrolled"
    end
  end
end
