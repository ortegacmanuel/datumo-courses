defmodule CoursesWeb.PagesTest do
  # The pages over the model (datumo_live), as a person uses them.
  use CoursesWeb.ConnCase, async: false

  import Phoenix.LiveViewTest

  # A student, signed in as people are: an account of datumo_auth.
  setup do
    {:ok, conn: signed_in([:student])}
  end

  # A new account with these roles, signed in at /sign-in.
  defp signed_in(roles) do
    email = "#{System.unique_integer([:positive])}@example.test"
    password = "a password long enough #{System.unique_integer([:positive])}"
    auth = &Courses.Model.execute("datumo.auth/" <> &1, &2, :system)

    {:ok, _} = auth.("Register account", %{email: email, password: password})
    for role <- roles, do: {:ok, _} = auth.("Grant role", %{email: email, role: to_string(role)})

    conn = post(build_conn(), "/sign-in", session: %{email: email, password: password})
    assert redirected_to(conn) == "/"
    recycle(conn)
  end

  defp open_course(title, capacity) do
    {:ok, [%{course_id: id}]} =
      Courses.Model.execute("Open course", %{"title" => title, "capacity" => capacity}, :system)

    id
  end

  test "a state change's form: the fields a person fills, done, then on a page showing it" do
    admin = signed_in([:admin])
    {:ok, form, html} = live(admin, "/open-a-course")
    assert html =~ "Title"
    assert html =~ "Capacity"
    refute html =~ ~s(name="command[course_id]")

    assert form |> element("#form-open-course") |> render_change(%{command: %{title: ""}}) =~
             "can&#39;t be blank"

    # No return_to: the first page that shows the new course (the loop).
    {:ok, _view, html} =
      form
      |> element("#form-open-course")
      |> render_submit(%{command: %{title: "Elixir 101", capacity: "2"}})
      |> follow_redirect(admin, "/course-catalogue")

    assert html =~ "Done"
    assert html =~ "Elixir 101"
    assert html =~ "/enroll-in-a-course?course_id="
  end

  test "a student acts for themselves: no student field to fill", %{conn: conn} do
    {:ok, _form, html} = live(conn, "/enroll-in-a-course")
    assert html =~ ~s(name="command[course_id]")
    refute html =~ ~s(name="command[student_id]")
  end

  test "a refusal in the model's words", %{conn: conn} do
    {:ok, form, _html} = live(conn, "/enroll-in-a-course?course_id=nope")

    html =
      form |> element("#form-enroll-student") |> render_submit(%{command: %{course_id: "nope"}})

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
    {:ok, _view, html} = live(conn, "/open-a-course")
    assert html =~ "You aren&#39;t allowed to do this."
    refute html =~ ~s(href="/open-a-course")
  end

  describe "signing in" do
    test "a wrong password: the same answer as no account, and nobody signed in" do
      conn =
        post(build_conn(), "/sign-in",
          session: %{email: "who@example.test", password: "nope nope nope nope"}
        )

      assert html_response(conn, 401) =~ "don&#39;t match an account"
      assert get_session(conn, "auth_token") == nil
    end

    test "signed in, the bar offers to sign out; signed out, nobody again", %{conn: conn} do
      {:ok, _view, html} = live(conn, "/")
      assert html =~ ~s(href="/sign-out")
      assert html =~ ~s(id="section-my-courses")

      conn = conn |> delete("/sign-out") |> recycle()
      {:ok, _view, html} = live(conn, "/")
      assert html =~ ~s(href="/sign-in")
      refute html =~ ~s(id="section-my-courses")
    end
  end

  describe "the home" do
    test "nobody signed in: the landing, the public catalogue and no choices", %{conn: conn} do
      open_course("Elixir 101", 2)
      {:ok, _view, html} = live(build_conn(), "/")
      assert html =~ ~s(id="section-course-catalogue")
      assert html =~ "Elixir 101"
      refute html =~ "/enroll-in-a-course"
      refute html =~ "/open-a-course"
      refute html =~ "My courses"
    end

    test "an admin starts from opening a course" do
      {:ok, _view, html} = live(signed_in([:admin]), "/")
      assert html =~ ~s(href="/open-a-course?return_to=%2F")
      assert html =~ ~s(id="section-course-catalogue")
      refute html =~ ~s(id="section-my-courses")
    end

    test "an admin is a student too: the admin's home first, the student's a link away" do
      conn = signed_in([:admin])
      {:ok, _view, html} = live(conn, "/")
      assert html =~ ~s(href="/open-a-course?return_to=%2F")
      assert html =~ ~s(href="/?as=student")

      {:ok, _view, html} = live(conn, "/?as=student")
      assert html =~ ~s(id="section-my-courses")
      refute html =~ ~s(href="/open-a-course?return_to)
    end

    test "an account with no role is a student: whoever signs up takes courses" do
      {:ok, _view, html} = live(signed_in([]), "/")
      assert html =~ ~s(id="section-my-courses")
      refute html =~ "/open-a-course"
    end

    test "a student chooses, and comes back to the home changed", %{conn: conn} do
      id = open_course("Elixir 101", 2)
      {:ok, home, html} = live(conn, "/")
      assert html =~ ~s(id="section-my-courses")
      refute home |> element("#section-my-courses") |> render() =~ "Elixir 101"

      enroll = "/enroll-in-a-course?" <> URI.encode_query(course_id: id, return_to: "/")
      assert html =~ Phoenix.HTML.html_escape(enroll) |> Phoenix.HTML.safe_to_string()

      {:ok, form, _html} = live(conn, enroll)

      {:ok, home, html} =
        form
        |> element("#form-enroll-student")
        |> render_submit(%{command: %{course_id: id}})
        |> follow_redirect(conn, "/")

      assert html =~ "Done"
      mine = home |> element("#section-my-courses") |> render()
      assert mine =~ "Elixir 101"
      assert mine =~ "Enrolled"
    end
  end
end
