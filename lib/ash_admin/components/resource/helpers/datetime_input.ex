# SPDX-FileCopyrightText: 2020 ash_admin contributors <https://github.com/ash-project/ash_admin/graphs/contributors>
#
# SPDX-License-Identifier: MIT

defmodule AshAdmin.Components.Resource.Helpers.DatetimeInput do
  @moduledoc """
  A date and time input shows a time up to the minute, or as exact as its `datetime_step`. What it
  leaves out would be lost by saving the form, so an unchanged time is saved as it was.
  """

  @types [Ash.Type.UtcDatetime, Ash.Type.UtcDatetimeUsec, Ash.Type.DateTime]

  @doc "The input's `step`, in seconds."
  def step(resource, name) do
    case AshAdmin.Resource.field(resource, name) do
      %{datetime_step: step} when is_binary(step) -> step
      _ -> "60"
    end
  end

  @doc "The text the input shows for a time. Anything else is left as it is."
  def value(%DateTime{} = time, step), do: time |> DateTime.to_naive() |> value(step)

  def value(%NaiveDateTime{} = time, step) do
    case Float.parse(step) do
      {seconds, _} when seconds >= 60 -> time |> NaiveDateTime.to_iso8601() |> String.slice(0, 16)
      {seconds, _} when seconds >= 1 -> time |> NaiveDateTime.truncate(:second) |> to_text()
      _ -> time |> NaiveDateTime.truncate(:millisecond) |> to_text()
    end
  end

  def value(value, _step), do: value

  @doc "Puts the record's own time in the params of a form wherever its input still shows it."
  def keep_unchanged(params, %{data: data, resource: resource}) when is_map(data) do
    for %{name: name, type: type} when type in @types <- Ash.Resource.Info.attributes(resource),
        key = to_string(name),
        time = Map.get(data, name),
        same_time?(params[key], value(time, step(resource, name))),
        reduce: params do
      params -> Map.put(params, key, time)
    end
  end

  def keep_unchanged(params, _form), do: params

  # A browser leaves out seconds that are zero
  defp same_time?(sent, shown) when is_binary(sent) and is_binary(shown) do
    with {:ok, sent} <- parse(sent), {:ok, shown} <- parse(shown) do
      NaiveDateTime.compare(sent, shown) == :eq
    else
      _ -> false
    end
  end

  defp same_time?(_sent, _shown), do: false

  defp parse(<<_::binary-size(16)>> = text), do: NaiveDateTime.from_iso8601(text <> ":00")
  defp parse(text), do: NaiveDateTime.from_iso8601(text)

  defp to_text(time), do: NaiveDateTime.to_iso8601(time)
end
