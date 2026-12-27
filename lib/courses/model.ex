defmodule Courses.Model do
  @moduledoc """
  The event model: every slice, its parts and its scenarios. It's the one
  source of truth: the board and the IDE (`mix datumo.ide`) show it, they
  don't own it. Checked when it compiles (`Datumo.Model`).

  It starts empty. A slice comes in through a generator, which writes its
  entry here and its files under `lib/courses/slices/`:

      mix datumo.gen.state_change "Add book" --chapter "Lending" \\
        --command "AddBook book_id:string title:string" \\
        --event "BookAdded book_id:string:tag title:string" \\
        --access member
      mix datumo.gen.state_view "Catalogue" --chapter "Lending" --reads BookAdded \\
        --access member

  It's also the entry point: callers use `execute/3` and `read/3` with the
  actor (`Courses.Identity`).
  """
  use Datumo.Model,
    name: "Courses",
    store: {Courses.Application, :fact_db, []},
    identity: Courses.Identity

  alias Courses.Slices

  pack Datumo.Auth,
    version: 1,
    hooks: Courses.Packs.Auth,
    roles: [:admin, :student],
    session: "auth_token",
    access: ["Register account": :public]

  actors do
    actor :admin, "Administrator"
    actor :student, "Student", people: ["Ana", "Bo", "Cy", "Dee"]
    actor :public, "Visitor"
  end

  chapter "Enrollment" do
    state_change "Open course" do
      screen "Open a course"

      command OpenCourse,
        course_id: generated("c1", :id),
        title: "Elixir 101",
        capacity: 2

      event CourseOpened,
        course_id: tag("c1"),
        title: "Elixir 101",
        capacity: 2

      scenarios do
        scenario "A course needs at least one seat" do
          given []
          decide %OpenCourse{course_id: "c1", title: "Elixir 101", capacity: 0}
          expect({:error, :no_seats}, says: "A course needs at least one seat.")
        end
      end

      access :admin
    end

    # One course, no seat taken: a student may enroll.
    state_view "Course catalogue" do
      reads Slices.OpenCourse.CourseOpened

      read_model Slices.CourseCatalogue.ReadModel,
        rows: [
          [
            course_id: "c1",
            title: "Elixir 101",
            capacity: 2,
            seated: derived(0),
            next_step: step("Enroll student")
          ]
        ]

      scenarios do
        scenario "Every course, with its seats taken" do
          given [
            %Slices.OpenCourse.CourseOpened{course_id: "c2", title: "Phoenix", capacity: 10},
            %Slices.OpenCourse.CourseOpened{course_id: "c1", title: "Elixir 101", capacity: 2},
            %Slices.EnrollStudent.StudentEnrolled{course_id: "c1", student_id: "ana"},
            %Slices.EnrollStudent.StudentEnrolled{course_id: "c1", student_id: "bo"},
            %Slices.LeaveCourse.StudentLeftCourse{course_id: "c1", student_id: "bo"},
            %Slices.PromoteFromWaitlist.StudentPromoted{course_id: "c1", student_id: "cy"}
          ]

          read nil

          expect [
            %{
              course_id: "c1",
              title: "Elixir 101",
              capacity: 2,
              seated: 2,
              next_step: "Join waitlist"
            },
            %{
              course_id: "c2",
              title: "Phoenix",
              capacity: 10,
              seated: 0,
              next_step: "Enroll student"
            }
          ]
        end

        scenario "No course opened, an empty catalogue" do
          given []
          read nil
          expect []
        end
      end

      access :public
      screen "Course catalogue"
    end

    state_change "Enroll student" do
      screen "Enroll in a course"

      command EnrollStudent,
        course_id: "c1",
        student_id: generated("ana", actor: :account_id)

      event StudentEnrolled,
        course_id: tag("c1"),
        student_id: tag("ana")

      by "Ana"
      access :student
    end

    # Ana is in Elixir 101.
    state_view "My courses" do
      reads [Slices.OpenCourse.CourseOpened, Slices.EnrollStudent.StudentEnrolled]

      read_model Slices.MyCourses.ReadModel,
        args: [student_id: "ana"],
        rows: [[course_id: "c1", title: "Elixir 101", status: derived("enrolled")]]

      by "Ana"
      access :student
      screen "My courses"
    end

    state_change "Leave course" do
      screen "My courses"

      command LeaveCourse,
        course_id: "c1",
        student_id: generated("ana", actor: :account_id)

      event StudentLeftCourse,
        course_id: tag("c1"),
        student_id: tag("ana")

      by "Ana"
      access :student
    end

    # Ana has left: her courses are empty.
    repeats "My courses", as: "Ana has left", by: "Ana" do
      reads Slices.LeaveCourse.StudentLeftCourse
      read_model Slices.MyCourses.ReadModel, args: [student_id: "ana"], rows: []
    end

    # The seats fill again: Bo, then Cy. Elixir 101 is full.
    repeats "Enroll student", as: "Bo enrolls", by: "Bo" do
      command EnrollStudent, course_id: "c1", student_id: "bo"
      event StudentEnrolled, course_id: "c1", student_id: "bo"
    end

    repeats "Enroll student", as: "Cy enrolls", by: "Cy" do
      command EnrollStudent, course_id: "c1", student_id: "cy"
      event StudentEnrolled, course_id: "c1", student_id: "cy"
    end

    # Two seats taken: Elixir 101 is full, the next step is the waitlist.
    repeats "Course catalogue", as: "Elixir 101 is full", by: "Dee" do
      reads [Slices.EnrollStudent.StudentEnrolled, Slices.LeaveCourse.StudentLeftCourse]

      read_model Slices.CourseCatalogue.ReadModel,
        rows: [
          [
            course_id: "c1",
            title: "Elixir 101",
            capacity: 2,
            seated: 2,
            next_step: "Join waitlist"
          ]
        ]
    end
  end

  chapter "Waitlist" do
    state_change "Join waitlist" do
      screen "Join the waitlist"

      command JoinWaitlist,
        course_id: "c1",
        student_id: generated("dee", actor: :account_id)

      event StudentWaitlisted,
        course_id: tag("c1"),
        student_id: tag("dee")

      by "Dee"
      access :student
    end

    repeats "My courses", as: "Dee is waiting", by: "Dee" do
      reads Slices.JoinWaitlist.StudentWaitlisted

      read_model Slices.MyCourses.ReadModel,
        args: [student_id: "dee"],
        rows: [[course_id: "c1", title: "Elixir 101", status: "waitlisted"]]
    end

    # Elixir 101 is full: no seat to fill yet.
    state_view "Seats to fill" do
      reads [
        Slices.OpenCourse.CourseOpened,
        Slices.EnrollStudent.StudentEnrolled,
        Slices.LeaveCourse.StudentLeftCourse,
        Slices.JoinWaitlist.StudentWaitlisted
      ]

      read_model Slices.SeatsToFill.ReadModel, rows: []
    end

    # A seat for Dee: Bo leaves.
    repeats "Leave course", as: "Bo leaves", by: "Bo" do
      command LeaveCourse, course_id: "c1", student_id: "bo"
      event StudentLeftCourse, course_id: "c1", student_id: "bo"
    end

    repeats "Seats to fill", as: "A seat for Dee" do
      read_model Slices.SeatsToFill.ReadModel, rows: [[course_id: "c1", student_id: "dee"]]
    end

    automation "Promote from waitlist" do
      processor Slices.PromoteFromWaitlist.Processor, name: "Waitlist promoter"
      todo "Seats to fill", row: [course_id: "c1", student_id: "dee"]

      command PromoteStudent, course_id: "c1", student_id: "dee"

      event StudentPromoted,
        course_id: tag("c1"),
        student_id: tag("dee")

      by "Dee"
    end

    # Dee has the seat: nothing left to fill, Elixir 101 full again.
    repeats "Seats to fill", as: "Nothing left to fill" do
      reads Slices.PromoteFromWaitlist.StudentPromoted
      read_model Slices.SeatsToFill.ReadModel, rows: []
    end

    repeats "Course catalogue", as: "Full again" do
      reads Slices.PromoteFromWaitlist.StudentPromoted

      read_model Slices.CourseCatalogue.ReadModel,
        rows: [
          [
            course_id: "c1",
            title: "Elixir 101",
            capacity: 2,
            seated: 2,
            next_step: "Join waitlist"
          ]
        ]
    end

    repeats "My courses", as: "Dee is in", by: "Dee" do
      reads Slices.PromoteFromWaitlist.StudentPromoted

      read_model Slices.MyCourses.ReadModel,
        args: [student_id: "dee"],
        rows: [[course_id: "c1", title: "Elixir 101", status: "enrolled"]]
    end
  end

  personal_purposes do
    purpose :account, erase: :on_request
  end
end
