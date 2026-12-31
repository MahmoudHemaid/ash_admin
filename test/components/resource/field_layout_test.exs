# SPDX-FileCopyrightText: 2020 ash_admin contributors <https://github.com/ash-project/ash_admin/graphs/contributors>
#
# SPDX-License-Identifier: MIT

defmodule AshAdmin.Test.Components.Resource.FieldLayoutTest do
  @moduledoc false
  use ExUnit.Case, async: true

  alias AshAdmin.Components.Resource.Helpers.FieldLayout

  defmodule Address do
    @moduledoc false
    use Ash.Resource, data_layer: :embedded

    attributes do
      attribute(:city, :string, public?: true)
      attribute(:zip, :string, public?: true)
    end
  end

  defmodule Location do
    @moduledoc false
    use Ash.Resource, data_layer: :embedded

    attributes do
      attribute(:state, :string, public?: true)
      attribute(:shipping, Address, public?: true)
      attribute(:billing, Address, public?: true)
    end
  end

  defp widths(types) do
    types
    |> Enum.map(&%{name: :field, type: &1})
    |> FieldLayout.place(Location)
    |> Enum.map(&elem(&1, 1))
  end

  test "values share a row, and the last one of an odd number gets its own" do
    assert widths([Ash.Type.String, Ash.Type.Date, {:array, Ash.Type.String}]) ==
             [:half, :half, :full]
  end

  test "boxes of values share a row with each other, not with values" do
    assert widths([Ash.Type.String, Address, Address]) == [:full, :half, :half]
    assert widths([Address, Ash.Type.String, Ash.Type.String]) == [:full, :half, :half]
  end

  test "a box with boxes in it, and anything without a fixed shape, takes the row" do
    assert widths([Location, Location]) == [:full, :full]
    assert widths([Ash.Type.Map, Ash.Type.Map]) == [:full, :full]
    assert widths([{:array, Address}, {:array, Address}]) == [:full, :full]
  end
end
