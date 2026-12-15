defmodule CoursesWeb.PageControllerTest do
  use CoursesWeb.ConnCase

  test "GET / is the home: for nobody signed in, the landing", %{conn: conn} do
    conn = get(conn, ~p"/")
    assert html_response(conn, 200) =~ ~s(id="section-course-catalogue")
  end
end
