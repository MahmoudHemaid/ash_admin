# SPDX-FileCopyrightText: 2020 ash_admin contributors <https://github.com/ash-project/ash_admin/graphs/contributors>
#
# SPDX-License-Identifier: MIT

defmodule AshAdmin.Components.Resource.DataTable.Filters do
  @moduledoc false
  # The table's toolbar: search, a menu to add a filter, and a chip for each filter in use.
  #
  # Every filter has a popover that stays in Cinder's form, so changing one still submits the
  # others. The `DataTable` hook opens and places them, by the `data-` attributes set here.
  use Phoenix.Component

  import AshAdmin.CoreComponents,
    only: [button_class: 1, check_class: 0, control_class: 0, icon: 1, menu_class: 0]

  alias AshAdmin.Components.Resource.DataTable.Columns
  alias AshAdmin.Components.Resource.Helpers.CompactValue

  # Lists longer than this get a search box
  @long_list 7

  attr :id, :string, required: true
  attr :controls, :map, required: true
  attr :resource, :any, required: true

  def toolbar(assigns) do
    filters = assigns.controls.filters |> Keyword.values() |> ids_last(assigns.resource)

    assigns =
      assign(assigns, filters: filters, active: Enum.reject(filters, &(summary(&1) == "")))

    ~H"""
    <%!-- The padding leaves room for the columns menu --%>
    <div class="flex flex-wrap items-center gap-2 pr-20 sm:pr-52">
      <Cinder.Controls.render_search
        search={@controls.search}
        theme={
          Map.merge(@controls.theme, %{
            filter_label_class: "sr-only",
            filter_input_wrapper_class: "w-full sm:w-auto"
          })
        }
        target={@controls.target}
      />
      <.add_menu :if={@filters != []} id={"#{@id}-filter-menu"} filters={@filters -- @active} />
      <.chip :for={filter <- @active} filter={filter} target={@controls.target} />
      <button
        :if={length(@active) > 1}
        type="button"
        data-cinder-clear
        phx-click="clear_all_filters"
        phx-target={@controls.target}
        class={[button_class(:ghost), "h-9"]}
      >
        Clear all
      </button>
    </div>
    <div
      id={"#{@id}-filters"}
      data-filters
      class="group/filters data-[all]:grid data-[all]:mt-3 gap-4 sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-4 data-[all]:max-h-72 overflow-y-auto"
    >
      <%= for filter <- @filters do %>
        <.trigger :if={!inline?(filter)} filter={filter} />
        <.popover id={"#{@id}-filter-#{filter.field}"} filter={filter} controls={@controls} />
      <% end %>
    </div>
    """
  end

  attr :id, :string, required: true
  attr :filter, :map, required: true
  attr :controls, :map, required: true

  defp popover(assigns) do
    ~H"""
    <div
      id={@id}
      popover
      data-popover-menu
      data-filter={@filter.field}
      data-inline={inline?(@filter)}
      class={
        [
          "p-3 overflow-visible",
          menu_class(),
          if(@filter.type == :date_range, do: "w-[27rem] max-w-[calc(100vw-2rem)]", else: "w-64"),
          # Showing all filters lays the small ones out in place
          inline?(@filter) &&
            "group-data-[all]/filters:block group-data-[all]/filters:static group-data-[all]/filters:w-auto group-data-[all]/filters:p-0.5 group-data-[all]/filters:border-0 group-data-[all]/filters:shadow-none group-data-[all]/filters:bg-transparent"
        ]
      }
    >
      <div class="relative">
        <button
          :if={@filter.type != :boolean && summary(@filter) != ""}
          type="button"
          data-cinder-clear
          phx-click="clear_filter"
          phx-value-key={@filter.field}
          phx-target={@controls.target}
          aria-label={"Clear #{@filter.label}"}
          class="absolute right-0 top-0 z-10 text-xs text-slate-500 dark:text-slate-400 hover:text-slate-900 dark:hover:text-slate-100"
        >
          Clear
        </button>
        <%= case @filter.type do %>
          <% :boolean -> %>
            <.yes_no filter={@filter} />
          <% :multi_checkboxes -> %>
            <.checklist :if={options(@filter) != []} id={@id} filter={@filter} />
            <.typed_values :if={options(@filter) == []} id={@id} filter={@filter} />
          <% type -> %>
            <Cinder.Controls.render_filter
              filter={@filter}
              theme={
                Map.merge(@controls.theme, %{
                  filter_clear_button_class: "hidden",
                  filter_range_container_class:
                    if(type == :date_range,
                      do: "hidden",
                      else: @controls.theme.filter_range_container_class
                    )
                })
              }
              target={@controls.target}
              filter_values={@controls.filter_values}
              raw_filter_params={@controls.raw_filter_params}
            />
            <%!-- Drawn by calendar.js, which fills in the date inputs above --%>
            <div
              :if={type == :date_range}
              id={"#{@id}-calendar"}
              phx-update="ignore"
              data-calendar
              class="mt-2"
            />
        <% end %>
      </div>
    </div>
    """
  end

  attr :id, :string, required: true
  attr :filters, :list, required: true

  # Lists the filters not in use yet. Picking one opens its popover.
  defp add_menu(assigns) do
    ~H"""
    <button
      type="button"
      popovertarget={@id}
      data-filter-anchor
      class={[button_class(:secondary), "h-9"]}
    >
      <.icon name="hero-plus-mini" class="h-4 w-4" /> Filter
    </button>
    <div
      id={@id}
      popover
      data-popover-menu
      data-align="left"
      class={["w-60 p-1.5", menu_class()]}
    >
      <input
        id={"#{@id}-find"}
        phx-update="ignore"
        type="text"
        data-find-filter
        placeholder="Filter by…"
        aria-label="Find a column to filter by"
        autocomplete="off"
        class="w-full h-9 px-2 border-0 border-b border-slate-200 dark:border-slate-700 text-sm bg-transparent text-slate-900 dark:text-slate-100 focus:ring-0 focus:border-slate-300 dark:focus:border-slate-600"
      />
      <div class="max-h-72 overflow-y-auto pt-1">
        <button
          :for={filter <- @filters}
          id={"#{@id}-#{filter.field}"}
          type="button"
          data-open-filter={filter.field}
          data-filter-label={filter.label}
          class="flex items-center gap-2.5 [&[hidden]]:hidden w-full px-2 py-1.5 text-left text-sm rounded-md text-slate-700 dark:text-slate-300 hover:bg-slate-100 dark:hover:bg-slate-700 focus:outline-none focus:bg-slate-100 dark:focus:bg-slate-700"
        >
          <.icon
            name={filter_icon(filter)}
            class="h-4 w-4 shrink-0 text-slate-400"
          />
          <span class="truncate">{filter.label}</span>
        </button>
      </div>
      <button
        id={"#{@id}-all"}
        phx-update="ignore"
        type="button"
        data-toggle-all-filters
        class="w-full mt-1 px-2 py-2 text-left text-sm border-t border-slate-200 dark:border-slate-700 text-slate-500 dark:text-slate-400 hover:text-slate-900 dark:hover:text-slate-100"
      >
        Show all filters
      </button>
    </div>
    """
  end

  attr :filter, :map, required: true

  # Any, yes and no side by side, so every choice is one click away
  defp yes_no(assigns) do
    ~H"""
    <fieldset class="min-w-0">
      <legend class="mb-2 text-xs font-medium text-slate-600 dark:text-slate-400">
        {@filter.label}
      </legend>
      <div class="grid grid-cols-3 h-9 p-0.5 rounded-md bg-slate-100 dark:bg-slate-900 border border-slate-200 dark:border-slate-700">
        <label :for={{label, value} <- [{"Any", ""}, {"Yes", "true"}, {"No", "false"}]}>
          <input
            type="radio"
            name={@filter.name}
            value={value}
            checked={to_string(@filter.value) == value}
            class="peer sr-only"
          />
          <span class="flex h-full items-center justify-center text-sm rounded cursor-pointer text-slate-600 dark:text-slate-400 hover:text-slate-900 dark:hover:text-slate-100 peer-checked:bg-white dark:peer-checked:bg-slate-700 peer-checked:shadow-sm peer-checked:font-medium peer-checked:text-slate-900 dark:peer-checked:text-slate-100 peer-focus-visible:ring-2 peer-focus-visible:ring-slate-400/50">
            {label}
          </span>
        </label>
      </div>
    </fieldset>
    """
  end

  attr :id, :string, required: true
  attr :filter, :map, required: true

  # For values nobody can list, such as the tags of a list of texts. data_table.js adds the typed
  # ones. Those in use are ticked boxes, so a click or the space bar takes one out.
  defp typed_values(assigns) do
    assigns = assign(assigns, :picked, picked(assigns.filter))

    ~H"""
    <fieldset class="min-w-0">
      <legend class="mb-2 text-xs font-medium text-slate-600 dark:text-slate-400">
        {@filter.label}
      </legend>
      <div
        data-typed-values={@filter.name <> "[]"}
        class="flex flex-wrap gap-1.5 [&:has(label)]:mb-2 max-h-40 overflow-y-auto"
      >
        <label
          :for={value <- @picked}
          class={[
            "inline-flex max-w-full items-center gap-1 cursor-pointer hover:bg-slate-100 dark:hover:bg-slate-700 focus-within:ring-2 focus-within:ring-slate-400",
            CompactValue.badge_class()
          ]}
        >
          <input
            type="checkbox"
            name={@filter.name <> "[]"}
            value={value}
            checked
            aria-label={"Remove #{value}"}
            class="sr-only"
          />
          <span class="truncate">{value}</span>
          <.icon name="hero-x-mark-mini" class="h-3.5 w-3.5 shrink-0 text-slate-400" />
        </label>
      </div>
      <input
        id={"#{@id}-add"}
        phx-update="ignore"
        type="text"
        data-add-value
        placeholder="Whole value, then Enter"
        aria-label={"Add a #{@filter.label} value"}
        autocomplete="off"
        class={[control_class(), "h-9 px-2"]}
      />
    </fieldset>
    """
  end

  attr :id, :string, required: true
  attr :filter, :map, required: true

  # The values of an enum, any number of which can be picked
  defp checklist(assigns) do
    assigns =
      assign(assigns,
        options: options(assigns.filter),
        picked: picked(assigns.filter)
      )

    ~H"""
    <fieldset class="min-w-0">
      <legend class="mb-2 text-xs font-medium text-slate-600 dark:text-slate-400">
        {@filter.label}
      </legend>
      <input
        :if={length(@options) > long_list()}
        id={"#{@id}-find"}
        phx-update="ignore"
        type="text"
        data-find-option
        placeholder="Find a value"
        aria-label={"Find a #{@filter.label} value"}
        autocomplete="off"
        class={[control_class(), "h-8 mb-2 px-2"]}
      />
      <div class="max-h-64 overflow-y-auto p-1 -mx-1">
        <label
          :for={{label, value} <- @options}
          data-option
          class="flex items-center gap-2 py-1.5 [&[hidden]]:hidden text-sm cursor-pointer text-slate-600 dark:text-slate-400"
        >
          <input
            type="checkbox"
            name={@filter.name <> "[]"}
            value={to_string(value)}
            checked={to_string(value) in @picked}
            class={check_class()}
          />
          {label}
        </label>
      </div>
    </fieldset>
    """
  end

  attr :filter, :map, required: true

  # Stands in for a filter with a popover when all filters are shown
  defp trigger(assigns) do
    assigns = assign(assigns, :summary, summary(assigns.filter))

    ~H"""
    <div class="hidden group-data-[all]/filters:block min-w-0 p-0.5 space-y-2">
      <div class="text-xs font-medium text-slate-600 dark:text-slate-400">{@filter.label}</div>
      <button
        type="button"
        data-open-filter={@filter.field}
        class="flex w-full items-center justify-between gap-2 h-9 px-3 text-sm rounded-md border border-slate-200 dark:border-slate-700 bg-white dark:bg-slate-950 focus:outline-none focus-visible:ring-2 focus-visible:ring-slate-400/50"
      >
        <span class={[
          "truncate",
          if(@summary == "",
            do: "text-slate-500 dark:text-slate-400",
            else: "text-slate-900 dark:text-slate-100"
          )
        ]}>
          {if @summary == "", do: "Any", else: @summary}
        </span>
        <.icon
          name={filter_icon(@filter)}
          class="h-4 w-4 shrink-0 text-slate-400"
        />
      </button>
    </div>
    """
  end

  attr :filter, :map, required: true
  attr :target, :any, required: true

  defp chip(assigns) do
    ~H"""
    <span
      data-filter-chip={@filter.field}
      class="inline-flex shrink-0 items-center h-9 max-w-[calc(100%+5rem)] sm:max-w-sm rounded-md border border-slate-200 dark:border-slate-700 text-sm text-slate-500 dark:text-slate-400"
    >
      <button
        type="button"
        data-open-filter={@filter.field}
        class="inline-flex items-center min-w-0 h-full gap-1.5 pl-3 pr-1.5 rounded-l-md hover:bg-slate-100 dark:hover:bg-slate-800"
      >
        <span class="shrink-0 whitespace-nowrap">{@filter.label}</span>
        <span
          title={summary(@filter)}
          class="truncate font-medium text-slate-900 dark:text-slate-100"
        >
          {summary(@filter)}
        </span>
      </button>
      <button
        type="button"
        phx-click="clear_filter"
        phx-value-key={@filter.field}
        phx-target={@target}
        aria-label={"Remove the #{@filter.label} filter"}
        class="inline-flex items-center h-full px-2 rounded-r-md hover:bg-slate-100 dark:hover:bg-slate-800 hover:text-slate-900 dark:hover:text-slate-100"
      >
        <.icon name="hero-x-mark" class="h-3.5 w-3.5" />
      </button>
    </span>
    """
  end

  defp long_list, do: @long_list

  # Small enough to use in place, so these need no popover of their own when all filters are shown
  defp options(filter), do: Keyword.get(filter.options || [], :options, [])

  defp picked(filter), do: filter.value |> List.wrap() |> Enum.map(&to_string/1)

  defp inline?(%{type: type}), do: type in [:text, :number_range, :boolean]

  defp filter_icon(%{type: :date_range}), do: "hero-calendar"
  defp filter_icon(%{type: :number_range}), do: "hero-hashtag"
  defp filter_icon(%{type: :boolean}), do: "hero-check-circle"
  defp filter_icon(%{type: :text}), do: "hero-document-text"
  defp filter_icon(_filter), do: "hero-list-bullet"

  @doc "The filter's value in words, or an empty string when it is not set."
  def summary(%{type: :boolean, value: value}) do
    case to_string(value) do
      "true" -> "Yes"
      "false" -> "No"
      _ -> ""
    end
  end

  def summary(%{type: :multi_checkboxes, value: values, options: options}) do
    labels = Map.new(options[:options] || [], fn {label, value} -> {to_string(value), label} end)
    values |> List.wrap() |> Enum.map(&Map.get(labels, to_string(&1), &1)) |> value_summary()
  end

  def summary(%{value: value}), do: value_summary(value)

  defp value_summary([first, second | [_ | _] = rest]),
    do: "#{first}, #{second} +#{length(rest)}"

  defp value_summary(values) when is_list(values), do: Enum.join(values, ", ")

  defp value_summary(%{from: from, to: to}), do: date_summary(parse_date(from), parse_date(to))

  defp value_summary(%{min: min, max: max}) do
    case {to_string(min), to_string(max)} do
      {"", ""} -> ""
      {min, ""} -> "≥ #{min}"
      {"", max} -> "≤ #{max}"
      {min, max} -> "#{min} – #{max}"
    end
  end

  defp value_summary(value) when is_map(value), do: ""

  defp value_summary(value), do: to_string(value)

  defp date_summary(nil, nil), do: ""
  defp date_summary(from, nil), do: "from #{long_date(from)}"
  defp date_summary(nil, to), do: "until #{long_date(to)}"
  defp date_summary(date, date), do: long_date(date)

  defp date_summary(%{year: year} = from, %{year: year} = to),
    do: "#{Calendar.strftime(from, "%b %-d")} – #{long_date(to)}"

  defp date_summary(from, to), do: "#{long_date(from)} – #{long_date(to)}"

  defp long_date(date), do: Calendar.strftime(date, "%b %-d, %Y")

  defp parse_date(value) do
    case value |> to_string() |> String.slice(0, 10) |> Date.from_iso8601() do
      {:ok, date} -> date
      _ -> nil
    end
  end

  # Looking something up by another record's id is rare next to filtering by a status or a date
  defp ids_last(filters, resource) do
    ids = Enum.map(Columns.id_columns(resource), &to_string/1)
    Enum.sort_by(filters, &(to_string(&1.field) in ids))
  end
end
