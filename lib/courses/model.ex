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
end
