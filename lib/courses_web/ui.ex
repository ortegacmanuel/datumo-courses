defmodule CoursesWeb.UI do
  @moduledoc """
  The app's components: the only ones its pages and `CoursesWeb.ModelComponents`
  use. Written by `mix datumo.live.install`, and yours from then on: change
  how they look here, keep what they take (their attrs and slots), and every
  page follows. They use the design tokens of `assets/css/app.css`
  (`bg-panel`, `text-ink`, `border-line`…); the `learn-styleguide` agent
  skill, if you keep one, describes them.

  Accessibility lives here so no page can lose it: a field's label is tied to
  its input, an invalid input says so (`aria-invalid`) and points at its
  error (`aria-describedby`), a table's headers have a scope.
  """
  use Phoenix.Component

  @doc "A page's title, with what it belongs to above it and actions beside it."
  attr :title, :string, required: true
  attr :kicker, :string, default: nil
  slot :actions

  def header(assigns) do
    ~H"""
    <header class="mb-6 flex flex-wrap items-end justify-between gap-4">
      <div>
        <p :if={@kicker} class="text-sm font-medium text-ink-soft">{@kicker}</p>
        <h1 class="font-display text-2xl font-semibold text-ink">{@title}</h1>
      </div>
      <div :if={@actions != []} class="flex gap-2">{render_slot(@actions)}</div>
    </header>
    """
  end

  @doc "A box on the page."
  attr :class, :any, default: nil
  slot :inner_block, required: true

  def card(assigns) do
    ~H"""
    <section class={["rounded-box border border-line bg-panel p-5 shadow-sm", @class]}>
      {render_slot(@inner_block)}
    </section>
    """
  end

  @doc "A message about the page: `:note`, `:warn`, `:alert` or `:done`."
  attr :tone, :atom, default: :note, values: [:note, :warn, :alert, :done]
  attr :title, :string, default: nil
  attr :id, :string, default: nil
  slot :inner_block

  def notice(assigns) do
    ~H"""
    <div
      id={@id}
      role={if @tone == :alert, do: "alert", else: "status"}
      class={[
        "mb-4 rounded-box border px-4 py-3 text-sm",
        @tone == :note && "border-note/30 bg-note-soft text-note",
        @tone == :warn && "border-warn/30 bg-warn-soft text-warn",
        @tone == :alert && "border-alert/30 bg-alert-soft text-alert-deep",
        @tone == :done && "border-brand/30 bg-brand-soft text-brand-deep"
      ]}
    >
      <p :if={@title} class="font-semibold">{@title}</p>
      {render_slot(@inner_block)}
    </div>
    """
  end

  @doc "What a list shows when there's nothing in it."
  attr :title, :string, required: true
  slot :inner_block

  def empty(assigns) do
    ~H"""
    <div class="rounded-box border border-dashed border-line px-6 py-10 text-center">
      <p class="font-medium text-ink-soft">{@title}</p>
      <div :if={@inner_block != []} class="mt-2 text-sm text-ink-faint">
        {render_slot(@inner_block)}
      </div>
    </div>
    """
  end

  @doc """
  A button, or a link that looks like one when given `navigate`, `patch` or
  `href`. `variant`: `:primary`, `:secondary` or `:ghost`.
  """
  attr :variant, :atom, default: :primary, values: [:primary, :secondary, :ghost]
  attr :type, :string, default: "button"
  attr :navigate, :string, default: nil
  attr :patch, :string, default: nil
  attr :href, :string, default: nil
  attr :disabled, :boolean, default: false
  attr :class, :any, default: nil
  attr :rest, :global, include: ~w(form name value phx-disable-with)
  slot :inner_block, required: true

  def button(assigns) do
    assigns =
      assign(assigns, :classes, [
        "inline-flex items-center justify-center gap-2 rounded-field px-4 py-2 text-sm font-semibold",
        "focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-brand",
        "disabled:cursor-not-allowed disabled:opacity-50",
        assigns.variant == :primary && "bg-brand text-white hover:bg-brand-deep",
        assigns.variant == :secondary &&
          "border border-line bg-panel text-ink hover:bg-panel-deep",
        assigns.variant == :ghost && "text-brand hover:bg-brand-soft",
        assigns.class
      ])

    if assigns.navigate || assigns.patch || assigns.href do
      ~H"""
      <.link navigate={@navigate} patch={@patch} href={@href} class={@classes} {@rest}>
        {render_slot(@inner_block)}
      </.link>
      """
    else
      ~H"""
      <button type={@type} disabled={@disabled} class={@classes} {@rest}>
        {render_slot(@inner_block)}
      </button>
      """
    end
  end

  @doc """
  A form field: its label, its input and its errors (already in words),
  shown once the person has used the field or sent the form.
  `input`: an HTML input type, `"select"` (with `options`) or `"textarea"`.
  """
  attr :field, Phoenix.HTML.FormField, required: true
  attr :label, :string, required: true
  attr :input, :string, default: "text"
  attr :options, :list, default: []
  attr :required, :boolean, default: false
  attr :errors, :list, default: []
  attr :rest, :global, include: ~w(autocomplete placeholder step min max)
  slot :hint

  def field(assigns) do
    assigns =
      assigns
      |> assign(:id, assigns.field.id)
      |> assign(:error_id, assigns.field.id <> "-error")
      |> assign(:invalid, assigns.errors != [] and used_input?(assigns.field))

    ~H"""
    <div class="mb-4">
      <%= if @input == "checkbox" do %>
        <label for={@id} class="flex items-center gap-2 text-sm font-medium text-ink">
          <input type="hidden" name={@field.name} value="false" />
          <input
            type="checkbox"
            id={@id}
            name={@field.name}
            value="true"
            checked={Phoenix.HTML.Form.normalize_value("checkbox", @field.value)}
            aria-invalid={@invalid && "true"}
            aria-describedby={@invalid && @error_id}
            class="size-4 rounded border-line text-brand"
            {@rest}
          />
          {@label}
        </label>
      <% else %>
        <label for={@id} class="mb-1 block text-sm font-medium text-ink">{@label}</label>
        <select
          :if={@input == "select"}
          id={@id}
          name={@field.name}
          required={@required}
          aria-invalid={@invalid && "true"}
          aria-describedby={@invalid && @error_id}
          class={input_class(@invalid)}
          {@rest}
        >
          <option value=""></option>
          {Phoenix.HTML.Form.options_for_select(@options, @field.value)}
        </select>
        <textarea
          :if={@input == "textarea"}
          id={@id}
          name={@field.name}
          required={@required}
          aria-invalid={@invalid && "true"}
          aria-describedby={@invalid && @error_id}
          class={input_class(@invalid)}
          {@rest}
        >{Phoenix.HTML.Form.normalize_value("textarea", @field.value)}</textarea>
        <input
          :if={@input not in ["select", "textarea"]}
          type={@input}
          id={@id}
          name={@field.name}
          value={Phoenix.HTML.Form.normalize_value(@input, @field.value)}
          required={@required}
          aria-invalid={@invalid && "true"}
          aria-describedby={@invalid && @error_id}
          class={input_class(@invalid)}
          {@rest}
        />
      <% end %>
      <p :if={@hint != []} class="mt-1 text-sm text-ink-faint">{render_slot(@hint)}</p>
      <p :if={@invalid} id={@error_id} class="mt-1 text-sm text-alert-deep">
        {Enum.join(@errors, " ")}
      </p>
    </div>
    """
  end

  defp input_class(invalid) do
    [
      "block w-full rounded-field border bg-panel px-3 py-2 text-ink",
      "focus:border-brand focus:outline-none focus:ring-2 focus:ring-brand/20",
      if(invalid, do: "border-alert", else: "border-line")
    ]
  end

  @doc "A table: a `:col` slot per column (`label`), an optional `:action` slot per row."
  attr :id, :string, required: true
  attr :rows, :list, required: true

  slot :col, required: true do
    attr :label, :string
  end

  slot :action

  def table(assigns) do
    ~H"""
    <div class="overflow-x-auto rounded-box border border-line bg-panel">
      <table id={@id} class="w-full text-left text-sm">
        <thead class="bg-panel-deep text-ink-soft">
          <tr>
            <th :for={col <- @col} scope="col" class="px-4 py-2 font-medium">{col[:label]}</th>
            <th :if={@action != []} scope="col" class="px-4 py-2">
              <span class="sr-only">Actions</span>
            </th>
          </tr>
        </thead>
        <tbody>
          <tr :for={row <- @rows} class="border-t border-line">
            <td :for={col <- @col} class="px-4 py-2 text-ink">{render_slot(col, row)}</td>
            <td :if={@action != []} class="px-4 py-2 text-right">
              <div class="flex justify-end gap-2">
                <%= for action <- @action do %>
                  {render_slot(action, row)}
                <% end %>
              </div>
            </td>
          </tr>
        </tbody>
      </table>
    </div>
    """
  end

  @doc "Facts about one thing: an `:item` slot each (`label`)."
  slot :item, required: true do
    attr :label, :string
  end

  def facts(assigns) do
    ~H"""
    <dl class="grid gap-x-6 gap-y-3 sm:grid-cols-[max-content_1fr]">
      <%= for item <- @item do %>
        <dt class="text-sm font-medium text-ink-soft">{item[:label]}</dt>
        <dd class="text-ink">{render_slot(item)}</dd>
      <% end %>
    </dl>
    """
  end

  @doc "The flash messages."
  attr :flash, :map, required: true

  def flash_group(assigns) do
    ~H"""
    <div aria-live="polite">
      <.notice :if={msg = Phoenix.Flash.get(@flash, :info)} id="flash-info" tone={:done}>
        {msg}
      </.notice>
      <.notice :if={msg = Phoenix.Flash.get(@flash, :error)} id="flash-error" tone={:alert}>
        {msg}
      </.notice>
    </div>
    """
  end

  @doc "The navigation: the model's chapters, each with its pages (`Datumo.Live.nav/3`)."
  attr :nav, :list, required: true
  attr :current, :string, default: nil

  def nav(assigns) do
    ~H"""
    <nav aria-label="Main" class="space-y-6">
      <div :for={chapter <- @nav}>
        <p
          :if={chapter.chapter}
          class="mb-2 px-3 text-xs font-semibold uppercase tracking-wide text-ink-faint"
        >
          {chapter.chapter}
        </p>
        <ul class="space-y-1">
          <li :for={page <- chapter.pages}>
            <.link
              navigate={page.path}
              aria-current={page.title == @current && "page"}
              class={[
                "block rounded-field px-3 py-1.5 text-sm",
                if(page.title == @current,
                  do: "bg-brand-soft font-semibold text-brand-deep",
                  else: "text-ink-soft hover:bg-canvas hover:text-ink"
                )
              ]}
            >
              {page.label}
            </.link>
          </li>
        </ul>
      </div>
    </nav>
    """
  end
end
