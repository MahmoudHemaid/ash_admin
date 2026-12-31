# SPDX-FileCopyrightText: 2020 ash_admin contributors <https://github.com/ash-project/ash_admin/graphs/contributors>
#
# SPDX-License-Identifier: MIT

defmodule AshAdmin.Test.Components.Resource.SensitiveAttributeTest do
  @moduledoc false
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [rendered_to_string: 1]

  alias AshAdmin.Components.Resource.SensitiveAttribute

  defp html(value, viewed) do
    slot = [%{__slot__: :inner_block, inner_block: fn _, _ -> to_string(value) end}]

    %{__changed__: nil, value: value, viewed: viewed, inner_block: slot, myself: nil}
    |> SensitiveAttribute.render()
    |> rendered_to_string()
  end

  test "a hidden value is nowhere in the page" do
    refute html("ada@example.com", false) =~ "ada@example.com"
  end

  test "a shown value can be read in full, copied and hidden again" do
    for value <- ["ada@example.com", Ash.CiString.new("ada@example.com")] do
      html = html(value, true)
      assert html =~ ~s(title="ada@example.com")
      assert html =~ ~s(data-copy="ada@example.com")
      assert html =~ "Hide value"
    end
  end
end
