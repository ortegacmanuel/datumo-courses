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

  chapter "Enrollment" do
    state_change "Open course" do
      command Slices.OpenCourse.OpenCourse,
        fields: [course_id: :string, title: :string, capacity: :integer],
        generated: [:course_id]

      decider Slices.OpenCourse.Decider

      event Slices.OpenCourse.CourseOpened,
        fields: [course_id: :string, title: :string, capacity: :integer],
        tags: [:course_id]

      scenarios Slices.OpenCourse.Scenarios
      access :admin
    end

    state_change "Enroll student" do
      command Slices.EnrollStudent.EnrollStudent,
        fields: [course_id: :string, student_id: :string]

      decider Slices.EnrollStudent.Decider

      event Slices.EnrollStudent.StudentEnrolled,
        fields: [course_id: :string, student_id: :string],
        tags: [:course_id, :student_id]

      scenarios Slices.EnrollStudent.Scenarios
      access :student
    end

    state_change "Leave course" do
      command Slices.LeaveCourse.LeaveCourse, fields: [course_id: :string, student_id: :string]
      decider Slices.LeaveCourse.Decider

      event Slices.LeaveCourse.StudentLeftCourse,
        fields: [course_id: :string, student_id: :string],
        tags: [:course_id, :student_id]

      scenarios Slices.LeaveCourse.Scenarios
      access :student
    end

    state_view "Course catalogue" do
      read_model Slices.CourseCatalogue.ReadModel,
        returns: :list,
        fields: [course_id: :string, title: :string, capacity: :integer, seated: :integer]

      reads [
        Slices.OpenCourse.CourseOpened,
        Slices.EnrollStudent.StudentEnrolled,
        Slices.LeaveCourse.StudentLeftCourse,
        Slices.PromoteFromWaitlist.StudentPromoted
      ]

      scenarios Slices.CourseCatalogue.Scenarios
      access :student
    end
  end

  chapter "Waitlist" do
    state_change "Join waitlist" do
      command Slices.JoinWaitlist.JoinWaitlist, fields: [course_id: :string, student_id: :string]
      decider Slices.JoinWaitlist.Decider

      event Slices.JoinWaitlist.StudentWaitlisted,
        fields: [course_id: :string, student_id: :string],
        tags: [:course_id, :student_id]

      scenarios Slices.JoinWaitlist.Scenarios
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

      scenarios Slices.SeatsToFill.Scenarios
    end

    automation "Promote from waitlist" do
      processor Slices.PromoteFromWaitlist.Processor, name: "Waitlist promoter"
      todo "Seats to fill"

      command Slices.PromoteFromWaitlist.PromoteStudent,
        fields: [course_id: :string, student_id: :string]

      decider Slices.PromoteFromWaitlist.Decider

      event Slices.PromoteFromWaitlist.StudentPromoted,
        fields: [course_id: :string, student_id: :string],
        tags: [:course_id, :student_id]

      scenarios Slices.PromoteFromWaitlist.Scenarios
    end
  end
end
