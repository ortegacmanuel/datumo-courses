defmodule Courses.Slices.PromoteFromWaitlist.Processor do
  use Datumo.Processor

  @impl true
  def work(_row),
    do:
      raise(
        Datumo.NotWritten,
        "Promote from waitlist: work/1, the command for one row of Seats to fill"
      )
end
