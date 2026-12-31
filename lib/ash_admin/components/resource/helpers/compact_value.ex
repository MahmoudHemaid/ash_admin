# SPDX-FileCopyrightText: 2020 Zach Daniel
# SPDX-FileCopyrightText: 2020 ash_admin contributors <https://github.com/ash-project/ash_admin/graphs/contributors>
#
# SPDX-License-Identifier: MIT

defmodule AshAdmin.Components.Resource.Helpers.CompactValue do
  @moduledoc false
  use Phoenix.Component

  @tag_types [Ash.Type.String, Ash.Type.CiString, Ash.Type.Atom, Ash.Type.Integer]
  @cell_tags 2

  @doc """
  Renders ids, text, dates, booleans, enums, lists, maps and missing values so they are easy to scan.

  Returns nil for any other value. `:short` abbreviates ids, for table cells. The resource may give
  its enums colors.
  """
  def render(attribute, value, length, resource \\ nil)

  def render(attribute, %Ash.CiString{} = text, length, resource),
    do: render(attribute, to_string(text), length, resource)

  def render(attribute, text, length, _resource) when is_binary(text) and text != "" do
    cond do
      uuid?(attribute) ->
        copyable(%{value: text, text: id_text(text, length), class: "truncate font-mono text-xs"})

      attribute.type == Ash.Type.Binary || !String.valid?(text) ->
        nil

      length == :short ->
        copyable(%{value: text, text: text, class: "truncate"})

      # A text of several lines keeps them, which the caller takes care of
      !String.contains?(text, "\n") ->
        copyable(%{value: text, text: text, class: "min-w-0 break-words"})

      true ->
        nil
    end
  end

  def render(%{type: Ash.Type.Map}, map, :short, _resource)
      when is_map(map) and not is_struct(map) do
    case Jason.encode(map) do
      {:ok, json} -> copyable(%{value: json, text: json, class: "truncate font-mono text-xs"})
      _ -> nil
    end
  end

  # A cell shows the first few tags and counts the others. The count lists them all when it is
  # pointed at, focused or tapped, see hover_list.js.
  def render(%{type: {:array, type}}, [_ | _] = values, :short, _resource)
      when type in @tag_types do
    texts = Enum.map(values, &to_string/1)

    assigns = %{
      texts: texts,
      shown: Enum.take(texts, @cell_tags),
      more: length(texts) - @cell_tags
    }

    ~H"""
    <span class="inline-flex max-w-full items-center gap-1 align-middle">
      <span :for={text <- @shown} title={text} class={["min-w-0 truncate", badge_class()]}>{text}</span>
      <button
        :if={@more > 0}
        type="button"
        data-hover-list={Jason.encode!(@texts)}
        aria-label={"All #{length(@texts)}: #{Enum.join(@texts, ", ")}"}
        class={[
          "shrink-0 bg-slate-100 dark:bg-slate-800 hover:bg-slate-200 dark:hover:bg-slate-700 focus:outline-none focus-visible:ring-2 focus-visible:ring-slate-400",
          badge_class()
        ]}
      >
        +{@more}
      </button>
    </span>
    """
  end

  def render(%{type: {:array, _type}} = attribute, [], :short, resource),
    do: render(attribute, nil, :short, resource)

  def render(_attribute, %DateTime{} = datetime, _length, _resource) do
    assigns = %{
      full: DateTime.to_iso8601(datetime),
      short: Calendar.strftime(datetime, "%Y-%m-%d %H:%M %Z")
    }

    ~H"""
    <span title={@full}>{@short}</span>
    """
  end

  def render(_attribute, nil, _length, _resource) do
    assigns = %{}

    ~H"""
    <span class="text-slate-400 dark:text-slate-500">–</span>
    """
  end

  def render(_attribute, value, _length, _resource) when is_boolean(value) do
    assigns = %{value: value}

    ~H"""
    <span title={to_string(@value)}>
      <AshAdmin.CoreComponents.icon
        name={if @value, do: "hero-check", else: "hero-x-mark"}
        class={"h-4 w-4 " <> if(@value, do: "text-emerald-600 dark:text-emerald-400", else: "text-slate-400 dark:text-slate-500")}
      />
      <span class="sr-only">{to_string(@value)}</span>
    </span>
    """
  end

  def render(attribute, value, _length, resource) when is_atom(value) do
    if enum?(attribute) do
      colors = resource && AshAdmin.Resource.badge_colors(resource)[attribute.name]

      assigns = %{
        value: value,
        label: enum_label(attribute.type, value),
        dot: dot_class(colors[value])
      }

      ~H"""
      <span
        title={to_string(@value)}
        class={["inline-flex items-center gap-1.5", badge_class()]}
      >
        <%!-- Half a pixel down, to center on the lowercase letters --%>
        <span :if={@dot} class={["relative top-[0.5px] h-1.5 w-1.5 rounded-full", @dot]} />
        {@label}
      </span>
      """
    end
  end

  def render(_attribute, _value, _length, _resource), do: nil

  defp copyable(assigns) do
    ~H"""
    <span class="group/copyable inline-flex max-w-full items-center gap-1 align-middle">
      <span title={@value} class={@class}>{@text}</span>
      <.copy_button
        value={@value}
        class="opacity-0 group-hover/copyable:opacity-100 focus:opacity-100"
      />
    </span>
    """
  end

  attr :value, :string, required: true
  attr :class, :string, default: nil

  def copy_button(assigns) do
    ~H"""
    <button
      type="button"
      data-copy={@value}
      aria-label={"Copy #{@value}"}
      class={[
        "group/copy inline-flex shrink-0 p-1 rounded text-slate-400 hover:text-slate-900 dark:hover:text-slate-100",
        @class
      ]}
    >
      <AshAdmin.CoreComponents.icon
        name="hero-clipboard"
        class="h-3.5 w-3.5 group-data-[copied]/copy:hidden"
      />
      <AshAdmin.CoreComponents.icon
        name="hero-check"
        class="h-3.5 w-3.5 hidden group-data-[copied]/copy:inline-block"
      />
    </button>
    """
  end

  # Other forms of id, such as prefixed ones, may start with the part they all share
  defp id_text(<<start::binary-size(8), _::binary-size(24), rest::binary-size(4)>>, :short),
    do: start <> "…" <> rest

  defp id_text(id, _length), do: id

  def tag_types, do: @tag_types

  @doc "The one shape of an enum's value, a list's values and their count. Same as in hover_list.js."
  def badge_class do
    "px-2 text-xs leading-5 font-medium rounded-full border border-slate-200 dark:border-slate-700 text-slate-700 dark:text-slate-200"
  end

  @doc "Whether the field holds a UUID, also when its type is a custom one."
  def uuid?(%{type: type} = field) do
    Ash.Type.ash_type?(type) &&
      Ash.Type.storage_type(type, Map.get(field, :constraints) || []) == :uuid
  end

  def uuid?(_field), do: false

  @doc "Whether the field holds one of a fixed set of values."
  def enum?(%{type: type, constraints: constraints}) do
    constraints[:one_of] != nil ||
      (is_atom(type) && Spark.implements_behaviour?(type, Ash.Type.Enum))
  end

  def enum?(_field), do: false

  def enum_values(%{type: type, constraints: constraints}),
    do: constraints[:one_of] || type.values()

  # The label the enum declares, else its name, the same as in the filters
  defp enum_label(type, value) do
    label = if function_exported?(type, :label, 1), do: type.label(value)
    label || AshAdmin.Helpers.to_name(value)
  end

  defp dot_class(:green), do: "bg-emerald-500"
  defp dot_class(:amber), do: "bg-amber-500"
  defp dot_class(:red), do: "bg-rose-500"
  defp dot_class(:blue), do: "bg-sky-500"
  defp dot_class(_none), do: nil
end
