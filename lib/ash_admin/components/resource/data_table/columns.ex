# SPDX-FileCopyrightText: 2020 ash_admin contributors <https://github.com/ash-project/ash_admin/graphs/contributors>
#
# SPDX-License-Identifier: MIT

defmodule AshAdmin.Components.Resource.DataTable.Columns do
  @moduledoc false
  # Which columns the table has, how they are laid out, and the menu that hides them.
  use Phoenix.Component

  import AshAdmin.CoreComponents, only: [button_class: 1, icon: 1, menu_class: 0]
  import AshAdmin.Helpers, only: [to_name: 1]

  alias AshAdmin.Components.Resource.Helpers.CompactValue

  @sizes [xs: 8, sm: 10, md: 12, lg: 16, xl: 24]

  # By width in rem, spelled out for Tailwind to find
  @width_classes %{
    8 => "w-32",
    9 => "w-36",
    10 => "w-40",
    11 => "w-44",
    12 => "w-48",
    14 => "w-56",
    16 => "w-64",
    20 => "w-80",
    24 => "w-96"
  }

  attr :id, :string, required: true
  attr :resource, :any, required: true
  attr :hidden, :list, required: true
  attr :target, :any, required: true

  def menu(assigns) do
    assigns = assign(assigns, :id_columns, id_columns(assigns.resource))

    ~H"""
    <div class="absolute right-4 top-3 z-10">
      <button
        type="button"
        popovertarget={@id}
        class={[button_class(:secondary), "h-9"]}
      >
        <.icon name="hero-view-columns" class="h-4 w-4" />
        <span class="sr-only sm:not-sr-only">Columns</span>
        <span
          :if={@hidden != []}
          class="px-1.5 text-xs leading-5 rounded bg-slate-800 dark:bg-slate-200 text-white dark:text-slate-900"
        >
          {length(@hidden)} <span class="sr-only sm:not-sr-only">hidden</span>
        </span>
      </button>
      <div
        id={@id}
        popover
        data-popover-menu
        class={["w-60 max-h-96 overflow-y-auto p-1.5", menu_class()]}
      >
        <div class="flex items-center justify-between px-2 py-1.5 text-xs text-slate-500 dark:text-slate-400">
          Columns
          <button
            :if={@id_columns != []}
            type="button"
            phx-click="toggle_id_columns"
            phx-target={@target}
            class="font-medium text-slate-900 dark:text-slate-100 hover:underline"
          >
            {if @id_columns -- @hidden == [], do: "Show IDs", else: "Hide IDs"}
          </button>
        </div>
        <button
          :for={column <- ordered(@resource)}
          type="button"
          role="checkbox"
          aria-checked={to_string(column not in @hidden)}
          phx-click="toggle_column"
          phx-value-column={column}
          phx-target={@target}
          class="flex w-full items-center gap-2 px-2 py-1.5 text-left text-sm rounded-md text-slate-700 dark:text-slate-300 hover:bg-slate-100 dark:hover:bg-slate-700"
        >
          <span class={[
            "inline-flex items-center justify-center h-4 w-4 shrink-0 rounded border",
            if(column in @hidden,
              do: "border-slate-300 dark:border-slate-600",
              else:
                "border-slate-800 dark:border-slate-200 bg-slate-800 dark:bg-slate-200 text-white dark:text-slate-900"
            )
          ]}>
            <.icon
              :if={column not in @hidden}
              name="hero-check-mini"
              class="h-3 w-3"
            />
          </span>
          <span class="truncate">{to_name(column)}</span>
        </button>
      </div>
    </div>
    """
  end

  @doc "The table's columns, pinned ones first: further right they would cover the ones before."
  def ordered(resource) do
    pinned = AshAdmin.Resource.table_pinned_columns(resource) || []
    pinned ++ (AshAdmin.Resource.table_columns(resource) -- pinned)
  end

  def class(resource, field_name, hidden) do
    field = Ash.Resource.Info.field(resource, field_name)

    if field_name in hidden do
      "hidden"
    else
      [
        @width_classes[width(resource, field_name)],
        align_class(resource, field),
        pin_class(resource, field_name, hidden)
      ]
      |> Enum.filter(& &1)
      |> Enum.join(" ")
    end
  end

  @doc "The alignment the resource gives the column. Without one, numbers go right to line up."
  def align_class(resource, field) do
    case AshAdmin.Resource.table_column_alignments(resource)[field.name] do
      :left -> nil
      :center -> "text-center"
      :right -> "text-right"
      nil -> if numeric?(field) && !Map.get(field, :primary_key?), do: "text-right"
    end
  end

  # Phones have no room for pinned columns, so they scroll there
  defp pin_class(resource, field_name, hidden) do
    visible = ordered(resource) -- hidden

    pinned =
      case AshAdmin.Resource.table_pinned_columns(resource) do
        nil -> Enum.take(visible, 1)
        columns -> columns -- hidden
      end

    if field_name in pinned do
      left =
        pinned
        |> Enum.take_while(&(&1 != field_name))
        |> Enum.map(&width(resource, &1))
        |> Enum.sum()

      [
        "sm:sticky sm:z-[1] [th&]:sm:z-20 [td&]:bg-white dark:[td&]:bg-slate-900",
        "group-hover/row:[td&]:bg-slate-50 dark:group-hover/row:[td&]:bg-slate-800",
        if(left == 0, do: "sm:left-0", else: "sm:left-[#{left}rem]"),
        field_name == List.last(pinned) && "group-data-[scrolled]/table:sm:border-r"
      ]
      |> Enum.filter(& &1)
      |> Enum.join(" ")
    end
  end

  # In rem. The width comes from the resource, or from the type and the label, never from the
  # rows, so columns stay put when sorting, filtering or paging brings in other rows.
  defp width(resource, field_name) do
    case AshAdmin.Resource.table_column_widths(resource)[field_name] do
      nil ->
        label = String.length(to_name(field_name)) * 6.5 + 48
        width = max(label, value_width(Ash.Resource.Info.field(resource, field_name)))

        Enum.find([8, 9, 10, 11, 12, 14, 16, 20], 24, &(&1 * 16 >= width))

      size ->
        @sizes[size]
    end
  end

  # Room for the shown value with its buttons to copy and hide it
  defp value_width(%{sensitive?: true}), do: 224

  defp value_width(%{type: type})
       when type in [Ash.Type.UtcDatetime, Ash.Type.UtcDatetimeUsec, Ash.Type.DateTime],
       do: 176

  defp value_width(%{type: type}) when type in [Ash.Type.Boolean, Ash.Type.Date, Ash.Type.Atom],
    do: 128

  defp value_width(field) do
    cond do
      CompactValue.uuid?(field) -> 160
      numeric?(field) -> 128
      true -> 192
    end
  end

  defp numeric?(%{type: type}), do: type in [Ash.Type.Integer, Ash.Type.Decimal, Ash.Type.Float]
  defp numeric?(_field), do: false

  @doc "The columns holding other records' ids. The record's own id stays, to tell rows apart."
  def id_columns(resource) do
    primary_key = Ash.Resource.Info.primary_key(resource)

    Enum.filter(AshAdmin.Resource.table_columns(resource), fn name ->
      name not in primary_key && CompactValue.uuid?(Ash.Resource.Info.field(resource, name))
    end)
  end

  def sortable?(resource, field_name) do
    sortable_columns = AshAdmin.Resource.table_sortable_columns(resource)

    case sortable_columns do
      # If not specified, everything is sortable
      nil -> true
      list -> field_name in list
    end
  end

  @doc "What Cinder filters the column by. Enums can be filtered by several values at once."
  def filter_type(resource, field_name) do
    if filterable?(resource, field_name),
      do: resource |> Ash.Resource.Info.field(field_name) |> filter_for(),
      else: false
  end

  # A list is filtered by some of its values, picked when they are known, else typed. Other lists
  # have no filter, since Cinder would offer an empty choice.
  defp filter_for(%{type: {:array, type}, constraints: constraints}) do
    known? = CompactValue.enum?(%{type: type, constraints: constraints[:items] || []})
    if known? || type in [Ash.Type.String, Ash.Type.CiString], do: :multi_checkboxes, else: false
  end

  defp filter_for(field), do: if(CompactValue.enum?(field), do: :multi_checkboxes, else: true)

  defp filterable?(resource, field_name) do
    filterable_columns = AshAdmin.Resource.table_filterable_columns(resource)

    case filterable_columns do
      # If not specified, everything is filterable
      nil -> true
      list -> field_name in list && has_attribute?(resource, field_name)
    end
  end

  def searchable?(resource, field_name) do
    field_name in AshAdmin.Resource.table_searchable_columns(resource)
  end

  defp has_attribute?(resource, field_name) do
    Ash.Resource.Info.field(resource, field_name) != nil
  end
end
