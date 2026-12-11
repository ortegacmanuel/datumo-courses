# Courses

A small [Datumo](https://github.com/ortegacmanuel/datumo) app: students enroll
in courses with limited seats, take at most three courses, and wait in line
when a course is full; an automation gives a freed seat to the first student
waiting. It's the app the guide [Building
Courses](https://hexdocs.pm/datumo/building-courses.html) builds, step by step,
and its history is those steps: each slice generated with its scenarios, then
its leaves, one commit each.

    mix setup
    mix test           # every scenario of the model, and the architecture rules
    mix phx.server     # the model over HTTP (/api) and MCP (/mcp)

`./rebuild.sh` builds it again from nothing, the guide's way, and checks the
generators still write this `model.ex` and this code is still theirs and
green. Datumo's CI runs it on every push and release.

To start your Phoenix server:

* Run `mix setup` to install and setup dependencies
* Start Phoenix endpoint with `mix phx.server` or inside IEx with `iex -S mix phx.server`

Now you can visit [`localhost:4000`](http://localhost:4000) from your browser.

Ready to run in production? Please [check our deployment guides](https://phoenix.hexdocs.pm/deployment.html).

## Learn more

* Official website: https://www.phoenixframework.org/
* Guides: https://phoenix.hexdocs.pm/overview.html
* Docs: https://phoenix.hexdocs.pm
* Forum: https://elixirforum.com/c/phoenix-forum
* Source: https://github.com/phoenixframework/phoenix

## Datumo

Courses is a Datumo app: its event model is code, in
`lib/courses/model.ex`, and it's the one source of truth. It starts empty.

    mix setup          # dependencies, and the event store
    mix test           # every scenario of the model, and the architecture rules
    mix datumo.ide     # the model in the browser: view, verify, inspect

A slice comes in through a generator, which writes the model's entry and
the slice's files. What's left are the leaves, the bodies only a person (or
an agent) can write:

    mix datumo.gen.state_change "Add book" --chapter "Lending" \
      --command "AddBook book_id:string title:string" \
      --event "BookAdded book_id:string:tag title:string" \
      --access member
    mix datumo.leaves "Add book"    # what's left to write
    mix datumo.done "Add book"      # done when it passes

Also `mix datumo.gen.state_view`, `mix datumo.gen.automation`, and to change
a slice `mix datumo.gen.event`, `…gen.fields`, `…gen.reads`,
`…gen.scenario`, `mix datumo.deprecate`, `mix datumo.retire`.

The model over HTTP, checked as any caller is (`Courses.Identity`):

  * `/api`: commands and views as JSON (`Datumo.Web`), described at
    `openapi.json`, tried at `/api/docs` in development.
  * `/mcp`: the same as MCP tools (`Datumo.MCP`).

A caller sends `Authorization: Bearer <token>`; in development the token is
`dev-token` (`config/dev.exs`).

A deployed event never changes: run `mix datumo.freeze` when you deploy, and
CI runs `mix datumo.freeze --check`.
