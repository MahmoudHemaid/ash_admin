# SPDX-FileCopyrightText: 2020 ash_admin contributors <https://github.com/ash-project/ash_admin/graphs/contributors>
#
# SPDX-License-Identifier: MIT

defmodule AshAdmin.Test.Components.Resource.DataTableColumnsTest do
  @moduledoc false
  use ExUnit.Case, async: false

  import Phoenix.ConnTest
  import Phoenix.LiveViewTest

  alias AshAdmin.Components.Resource.DataTable.Columns

  @endpoint AshAdmin.Test.Endpoint

  test "pinned columns come first, each offset by the widths before it" do
    {:ok, view, _html} =
      live(build_conn(), "/api/admin?domain=Domain&resource=Blog&action_type=read")

    render_async(view)

    assert has_element?(view, "th:nth-child(1).w-64[class*='sm:left-0']", "Body")
    assert has_element?(view, "th:nth-child(2)[class*='sm:left-[16rem]']", "ID")
  end

  test "numbers go right, unless the resource aligns them or they identify the record" do
    align = &Columns.align_class(&1, struct(Ash.Resource.Attribute, &2))

    assert align.(AshAdmin.Test.Article, name: :words, type: Ash.Type.Integer) == "text-right"
    assert align.(AshAdmin.Test.Article, name: :title, type: Ash.Type.String) == nil

    assert align.(AshAdmin.Test.Article,
             name: :id,
             type: Ash.Type.Integer,
             primary_key?: true
           ) == nil

    assert align.(AshAdmin.Test.Blog, name: :body, type: Ash.Type.String) == "text-center"
  end

  test "layout options only accept table columns, known widths and three pins" do
    assert_raise RuntimeError, ~r/Invalid table_pinned_columns: \[:nope\]/, fn ->
      define(quote(do: table_pinned_columns([:nope])))
    end

    assert_raise RuntimeError, ~r/Invalid width for :a: :huge/, fn ->
      define(quote(do: table_column_widths(a: :huge)))
    end

    assert_raise RuntimeError, ~r/Invalid alignment for :a: :middle/, fn ->
      define(quote(do: table_column_alignments(a: :middle)))
    end

    assert_raise RuntimeError, ~r/At most 3 columns/, fn ->
      define(quote(do: table_pinned_columns([:id, :a, :b, :c])))
    end
  end

  defp define(option) do
    Code.eval_quoted(
      quote do
        defmodule unquote(Module.concat(__MODULE__, "R#{System.unique_integer([:positive])}")) do
          use Ash.Resource, domain: nil, extensions: [AshAdmin.Resource]

          attributes do
            uuid_primary_key(:id)
            attribute(:a, :string)
            attribute(:b, :string)
            attribute(:c, :string)
          end

          admin do
            unquote(option)
          end
        end
      end
    )
  end
end
