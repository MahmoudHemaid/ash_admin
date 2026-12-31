# SPDX-FileCopyrightText: 2020 Zach Daniel
# SPDX-FileCopyrightText: 2020 ash_admin contributors <https://github.com/ash-project/ash_admin/graphs/contributors>
#
# SPDX-License-Identifier: MIT

defmodule AshAdmin.Components.Resource.Helpers.FieldLayout do
  @moduledoc false

  @open_types [Ash.Type.Map, Ash.Type.Struct, Ash.Type.Keyword, Ash.Type.Tuple, Ash.Type.Union]

  @doc """
  Pairs each field with `:half` or `:full`, the part of the row it takes.

  Two values share a row, and so do two boxes of values. The types decide, never the values, so
  every record of a resource has the same layout.
  """
  def place(fields, resource), do: fields |> Enum.map(&{&1, kind(&1, resource)}) |> pair()

  defp pair([{first, kind}, {second, kind} | rest]) when kind != :wide,
    do: [{first, :half}, {second, :half} | pair(rest)]

  defp pair([{field, _kind} | rest]), do: [{field, :full} | pair(rest)]
  defp pair([]), do: []

  defp kind(field, resource) do
    type = unwrap(field.type)

    cond do
      match?(%{type: :long_text}, AshAdmin.Resource.field(resource, field.name)) -> :wide
      Ash.Type.embedded_type?(type) && !is_tuple(type) -> box_kind(type)
      value?(type) -> :value
      true -> :wide
    end
  end

  defp box_kind(resource) do
    values? = resource |> Ash.Resource.Info.attributes() |> Enum.all?(&value?(&1.type))
    if values?, do: :box, else: :wide
  end

  defp value?({:array, type}), do: value?(type)

  defp value?(type) do
    type = unwrap(type)
    type not in @open_types && !Ash.Type.embedded_type?(type)
  end

  defp unwrap(type) do
    if is_atom(type) && Ash.Type.NewType.new_type?(type),
      do: type |> Ash.Type.NewType.subtype_of() |> unwrap(),
      else: type
  end
end
