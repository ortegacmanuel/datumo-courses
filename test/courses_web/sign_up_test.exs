defmodule CoursesWeb.SignUpTest do
  use CoursesWeb.ConnCase

  import Phoenix.LiveViewTest

  test "a visitor signs up and is a student, with no role granted" do
    assert html_response(get(build_conn(), "/sign-up"), 200) =~ "Create an account"

    email = "#{System.unique_integer([:positive])}@example.test"

    conn =
      post(build_conn(), "/sign-up",
        account: %{email: email, password: "a password long enough to pass"}
      )

    assert redirected_to(conn) == "/"
    {:ok, _view, html} = live(recycle(conn), "/")
    assert html =~ ~s(id="section-my-courses")
    refute html =~ "/open-a-course"
  end

  test "a password that's too common is refused, in the model's words" do
    conn =
      post(build_conn(), "/sign-up",
        account: %{email: "someone@example.test", password: "password123456"}
      )

    assert html_response(conn, 422) =~ "Create an account"
  end
end
