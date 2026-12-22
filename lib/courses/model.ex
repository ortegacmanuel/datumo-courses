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
    message :no_seats, "A course needs at least one seat."
    message :no_such_course, "There's no such course."
    message :course_full, "The course is full: join its waitlist."
    message :already_enrolled, "You're already in this course."
    message :too_many_courses, "You're in as many courses as you may take."
    message :not_enrolled, "You aren't in this course."
    message :seats_free, "The course has seats: enroll instead."
    message :already_waiting, "You're already on its waitlist."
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

      decider Slices.OpenCourse.Decider

      event Slices.OpenCourse.CourseOpened,
        fields: [course_id: :string, title: :string, capacity: :integer],
        tags: [:course_id]

      scenarios Slices.OpenCourse.Scenarios
      access :admin
    end

    state_change "Enroll student" do
      screen "Enroll in a course"

      command Slices.EnrollStudent.EnrollStudent,
        fields: [course_id: :string, student_id: :string],
        generated: [:student_id]

      decider Slices.EnrollStudent.Decider

      event Slices.EnrollStudent.StudentEnrolled,
        fields: [course_id: :string, student_id: :string],
        tags: [:course_id, :student_id]

      scenarios Slices.EnrollStudent.Scenarios
      access :student
    end

    state_change "Leave course" do
      screen "My courses"

      command Slices.LeaveCourse.LeaveCourse,
        fields: [course_id: :string, student_id: :string],
        generated: [:student_id]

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

      scenarios Slices.CourseCatalogue.Scenarios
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

      scenarios Slices.MyCourses.Scenarios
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

  personal_purposes do
    purpose :account, erase: :on_request
  end
end
