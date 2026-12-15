defmodule CoursesWeb.ModelComponents do
  @moduledoc """
  How a page shows the model: the shell around every page, a state change's
  form and a state view's table or facts. Written by
  `mix datumo.live.install`, yours from then on. The fields, columns, words
  and actions come from the model at runtime (`Datumo.Live`), so a change to
  the model needs no edit here; how they're laid out is decided here, with
  `CoursesWeb.UI`'s components.
  """
  use Phoenix.Component

  alias CoursesWeb.UI

  @doc "Every page: the navigation by chapter, the title, the flash, the content."
  attr :flash, :map, required: true
  attr :datumo, :map, required: true
  slot :inner_block, required: true
  slot :actions

  def shell(assigns) do
    ~H"""
    <div class="min-h-screen bg-canvas font-sans text-ink lg:grid lg:grid-cols-[16rem_1fr]">
      <aside class="border-b border-line bg-panel-deep px-4 py-6 lg:min-h-screen lg:border-b-0 lg:border-r">
        <UI.nav nav={@datumo.nav} current={@datumo.title} />
      </aside>
      <main class="mx-auto w-full max-w-5xl px-6 py-8">
        <UI.header title={@datumo.label} kicker={@datumo.chapter}>
          <:actions>{render_slot(@actions)}</:actions>
        </UI.header>
        <UI.flash_group flash={@flash} />
        <UI.notice :if={not @datumo.allowed?} tone={:alert}>{@datumo.forbidden}</UI.notice>
        <div :if={@datumo.allowed?}>{render_slot(@inner_block)}</div>
      </main>
    </div>
    """
  end

  @doc "A state change's form: its fields, its refusal, its button."
  attr :datumo, :map, required: true
  attr :form, Phoenix.HTML.Form, required: true

  def command_form(assigns) do
    ~H"""
    <UI.card class="max-w-xl">
      <UI.notice :if={@datumo.refusal} id="refusal" tone={:alert}>{@datumo.refusal}</UI.notice>
      <.form for={@form} id="command" phx-change="validate" phx-submit="submit">
        <UI.field
          :for={f <- @datumo.fields}
          field={@form[f.name]}
          label={f.label}
          input={f.input}
          options={f.options}
          required={f.required}
          errors={Map.get(@datumo.errors, f.name, [])}
        />
        <UI.button type="submit" phx-disable-with="…">{@datumo.submit}</UI.button>
      </.form>
    </UI.card>
    """
  end

  @doc "A state view: a table of its rows, or the facts of its one record."
  attr :datumo, :map, required: true

  def view(assigns) do
    ~H"""
    <UI.notice
      :if={@datumo.refusal}
      id={Datumo.Live.slug(@datumo.title) <> "-refusal"}
      tone={:alert}
    >
      {@datumo.refusal}
    </UI.notice>
    <%= cond do %>
      <% @datumo.refusal -> %>
      <% @datumo.list? and @datumo.rows == [] -> %>
        <UI.empty title={@datumo.empty} />
      <% @datumo.list? -> %>
        <UI.table id={Datumo.Live.slug(@datumo.title) <> "-rows"} rows={@datumo.rows}>
          <:col :let={row} :for={c <- @datumo.columns} label={c.label}>
            {cell(@datumo, c, row)}
          </:col>
          <:action :let={row} :for={a <- @datumo.actions}>
            <UI.button
              :if={Datumo.Live.offered?(a, row)}
              variant={:ghost}
              navigate={Datumo.Live.link(a, row)}
            >
              {a.label}
            </UI.button>
          </:action>
        </UI.table>
      <% @datumo.view == nil -> %>
        <UI.empty title={@datumo.empty} />
      <% true -> %>
        <UI.card>
          <UI.facts>
            <:item :for={c <- @datumo.columns} label={c.label}>
              {cell(@datumo, c, @datumo.view)}
            </:item>
          </UI.facts>
        </UI.card>
    <% end %>
    """
  end

  # A cell: the model's words for the value, or a quiet mark for nothing.
  defp cell(datumo, column, row) do
    value = Datumo.Live.value(row, column.name)

    case Datumo.Live.cell(datumo.model, datumo.title, column.name, value) do
      nil -> Phoenix.HTML.raw(~s(<span class="text-ink-faint" aria-label="none">·</span>))
      text -> text
    end
  end
end
