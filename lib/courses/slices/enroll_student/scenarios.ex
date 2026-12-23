defmodule Courses.Slices.EnrollStudent.Scenarios do
  use Datumo.Model.Scenarios, slice: "Enroll student"

  alias Courses.Slices.EnrollStudent.{EnrollStudent, StudentEnrolled}
  alias Courses.Slices.LeaveCourse.StudentLeftCourse
  alias Courses.Slices.OpenCourse.CourseOpened
  alias Courses.Slices.PromoteFromWaitlist.StudentPromoted

  scenario "A student takes a free seat" do
    given [%CourseOpened{course_id: "c1", title: "Elixir 101", capacity: 2}]
    decide %EnrollStudent{course_id: "c1", student_id: "ana"}
    expect {:ok, [%StudentEnrolled{course_id: "c1", student_id: "ana"}]}
  end

  scenario "There's no such course" do
    given []
    decide %EnrollStudent{course_id: "c1", student_id: "ana"}
    expect({:error, :no_such_course}, says: "There's no such course.")
  end

  scenario "A full course takes no one else" do
    given [
      %CourseOpened{course_id: "c1", title: "Elixir 101", capacity: 1},
      %StudentEnrolled{course_id: "c1", student_id: "bo"}
    ]

    decide %EnrollStudent{course_id: "c1", student_id: "ana"}
    expect({:error, :course_full}, says: "The course is full: join its waitlist.")
  end

  scenario "A student enrolls in a course once" do
    given [
      %CourseOpened{course_id: "c1", title: "Elixir 101", capacity: 2},
      %StudentEnrolled{course_id: "c1", student_id: "ana"}
    ]

    decide %EnrollStudent{course_id: "c1", student_id: "ana"}
    expect({:error, :already_enrolled}, says: "You're already in this course.")
  end

  scenario "A student takes at most three courses" do
    given [
      %CourseOpened{course_id: "c1", title: "Elixir 101", capacity: 2},
      %StudentEnrolled{course_id: "c2", student_id: "ana"},
      %StudentEnrolled{course_id: "c3", student_id: "ana"},
      %StudentEnrolled{course_id: "c4", student_id: "ana"}
    ]

    decide %EnrollStudent{course_id: "c1", student_id: "ana"}
    expect({:error, :too_many_courses}, says: "You're in as many courses as you may take.")
  end

  scenario "A seat a student left is free again" do
    given [
      %CourseOpened{course_id: "c1", title: "Elixir 101", capacity: 1},
      %StudentEnrolled{course_id: "c1", student_id: "bo"},
      %StudentLeftCourse{course_id: "c1", student_id: "bo"}
    ]

    decide %EnrollStudent{course_id: "c1", student_id: "ana"}
    expect {:ok, [%StudentEnrolled{course_id: "c1", student_id: "ana"}]}
  end

  scenario "A student promoted from the waitlist holds a seat" do
    given [
      %CourseOpened{course_id: "c1", title: "Elixir 101", capacity: 1},
      %StudentPromoted{course_id: "c1", student_id: "bo"}
    ]

    decide %EnrollStudent{course_id: "c1", student_id: "ana"}
    expect({:error, :course_full}, says: "The course is full: join its waitlist.")
  end
end
