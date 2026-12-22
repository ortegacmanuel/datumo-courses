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
        <.inputs fields={@datumo.fields} form={@form} errors={@datumo.errors} />
        <UI.button type="submit" phx-disable-with="…">{@datumo.submit}</UI.button>
      </.form>
    </UI.card>
    """
  end

  @doc """
  A form's fields. An id the page was handed (`carried`: the screen before
  chose it) stays in the form, hidden, unless it's wrong.
  """
  attr :fields, :list, required: true
  attr :form, Phoenix.HTML.Form, required: true
  attr :errors, :map, required: true

  def inputs(assigns) do
    ~H"""
    <%= for f <- @fields do %>
      <%= if Map.get(f, :carried) && Map.get(@errors, f.name, []) == [] do %>
        <input type="hidden" name={@form[f.name].name} value={@form[f.name].value} />
      <% else %>
        <UI.field
          field={@form[f.name]}
          label={f.label}
          input={f.input}
          options={f.options}
          required={f.required}
          errors={Map.get(@errors, f.name, [])}
        />
      <% end %>
    <% end %>
    """
  end

  @doc """
  A screen (`Datumo.Live.Screen`): the page's own actions, its views (each
  with its rows' actions, some run here), a form opened from a row, and
  the forms of its state changes no view leads to.
  """
  attr :datumo, :map, required: true

  def screen(assigns) do
    ~H"""
    <div class="space-y-8">
      <div :if={@datumo.page_actions != []} class="flex flex-wrap gap-2">
        <.act :for={a <- @datumo.page_actions} action={a} row={@datumo.args} />
      </div>
      <UI.card :if={@datumo.open} class="max-w-xl">
        <.screen_form form={@datumo.open} />
        <UI.button variant={:ghost} phx-click="close">×</UI.button>
      </UI.card>
      <section :for={s <- @datumo.sections} id={"section-" <> Datumo.Live.slug(s.title)}>
        <h2 :if={length(@datumo.sections) > 1} class="mb-3 text-lg font-semibold text-ink">
          {s.label}
        </h2>
        <.view datumo={s} />
      </section>
      <UI.card :for={f <- @datumo.forms} class="max-w-xl">
        <h2
          :if={length(@datumo.forms) > 1 or @datumo.sections != []}
          class="mb-3 text-lg font-semibold text-ink"
        >
          {f.label}
        </h2>
        <.screen_form form={f} />
      </UI.card>
    </div>
    """
  end

  attr :form, :map, required: true

  defp screen_form(assigns) do
    ~H"""
    <UI.notice :if={@form.refusal} tone={:alert}>{@form.refusal}</UI.notice>
    <.form
      for={@form.form}
      id={"form-" <> Datumo.Live.slug(@form.title)}
      phx-change="validate"
      phx-submit="submit"
    >
      <input type="hidden" name="slice" value={@form.title} />
      <.inputs fields={@form.fields} form={@form.form} errors={@form.errors} />
      <UI.button type="submit" phx-disable-with="…">{@form.submit}</UI.button>
    </.form>
    """
  end

  # An action: run here when its state change is on this screen, else a link.
  attr :action, :map, required: true
  attr :row, :map, required: true
  attr :variant, :atom, default: :secondary

  defp act(assigns) do
    ~H"""
    <UI.button
      :if={@action[:in_place]}
      variant={@variant}
      phx-click="act"
      phx-value-slice={@action.title}
      phx-value-row={Datumo.Live.Screen.encode(@action, @row)}
    >
      {@action.label}
    </UI.button>
    <UI.button :if={!@action[:in_place]} variant={@variant} navigate={Datumo.Live.link(@action, @row)}>
      {@action.label}
    </UI.button>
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
            <.act :if={Datumo.Live.offered?(a, row)} action={a} row={row} variant={:ghost} />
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
