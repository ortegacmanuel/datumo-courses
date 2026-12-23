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

  vocabulary do
    label :status, "Status", values: [enrolled: "Enrolled", waitlisted: "On the waitlist"]
  end

  actors do
    actor :admin, "Administrator"
    actor :student, "Student", home: [views: ["My courses", "Course catalogue"]]
    actor :public, "Visitor"
  end

  chapter "Enrollment" do
    state_change "Open course" do
      screen "Open a course"

      command Slices.OpenCourse.OpenCourse,
        fields: [course_id: :string, title: :string, capacity: :integer],
        generated: [:course_id]

      event Slices.OpenCourse.CourseOpened,
        fields: [course_id: :string, title: :string, capacity: :integer],
        tags: [:course_id]

      scenarios do
        scenario "A course opens with its seats" do
          given []
          decide %OpenCourse{course_id: "c1", title: "Elixir 101", capacity: 2}
          expect {:ok, [%CourseOpened{course_id: "c1", title: "Elixir 101", capacity: 2}]}
        end

        scenario "A course needs at least one seat" do
          given []
          decide %OpenCourse{course_id: "c1", title: "Elixir 101", capacity: 0}
          expect({:error, :no_seats}, says: "A course needs at least one seat.")
        end
      end

      access :admin
    end

    state_change "Enroll student" do
      screen "Enroll in a course"

      command Slices.EnrollStudent.EnrollStudent,
        fields: [course_id: :string, student_id: :string],
        generated: [:student_id]

      event Slices.EnrollStudent.StudentEnrolled,
        fields: [course_id: :string, student_id: :string],
        tags: [:course_id, :student_id]

      access :student
    end

    state_change "Leave course" do
      screen "My courses"

      command Slices.LeaveCourse.LeaveCourse,
        fields: [course_id: :string, student_id: :string],
        generated: [:student_id]

      event Slices.LeaveCourse.StudentLeftCourse,
        fields: [course_id: :string, student_id: :string],
        tags: [:course_id, :student_id]

      access :student
    end

    state_view "Course catalogue" do
      read_model Slices.CourseCatalogue.ReadModel,
        returns: :list,
        fields: [
          course_id: :string,
          title: :string,
          capacity: :integer,
          seated: :integer,
          next_step: :string
        ],
        next_step: :next_step

      reads [
        Slices.OpenCourse.CourseOpened,
        Slices.EnrollStudent.StudentEnrolled,
        Slices.LeaveCourse.StudentLeftCourse,
        Slices.PromoteFromWaitlist.StudentPromoted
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

    state_view "My courses" do
      read_model Slices.MyCourses.ReadModel,
        returns: :list,
        fields: [course_id: :string, title: :string, status: :string],
        args: [student_id: :string]

      reads [
        Slices.OpenCourse.CourseOpened,
        Slices.EnrollStudent.StudentEnrolled,
        Slices.LeaveCourse.StudentLeftCourse,
        Slices.PromoteFromWaitlist.StudentPromoted,
        Slices.JoinWaitlist.StudentWaitlisted
      ]

      access :student
      screen "My courses"
    end
  end

  chapter "Waitlist" do
    state_change "Join waitlist" do
      screen "Join the waitlist"

      command Slices.JoinWaitlist.JoinWaitlist,
        fields: [course_id: :string, student_id: :string],
        generated: [:student_id]

      event Slices.JoinWaitlist.StudentWaitlisted,
        fields: [course_id: :string, student_id: :string],
        tags: [:course_id, :student_id]

      access :student
    end

    state_view "Seats to fill" do
      read_model Slices.SeatsToFill.ReadModel

      reads [
        Slices.OpenCourse.CourseOpened,
        Slices.EnrollStudent.StudentEnrolled,
        Slices.LeaveCourse.StudentLeftCourse,
        Slices.JoinWaitlist.StudentWaitlisted,
        Slices.PromoteFromWaitlist.StudentPromoted
      ]
    end

    automation "Promote from waitlist" do
      processor Slices.PromoteFromWaitlist.Processor, name: "Waitlist promoter"
      todo "Seats to fill"

      command Slices.PromoteFromWaitlist.PromoteStudent,
        fields: [course_id: :string, student_id: :string]

      event Slices.PromoteFromWaitlist.StudentPromoted,
        fields: [course_id: :string, student_id: :string],
        tags: [:course_id, :student_id]
    end
  end

  personal_purposes do
    purpose :account, erase: :on_request
  end
end
