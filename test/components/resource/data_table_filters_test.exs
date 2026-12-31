# SPDX-FileCopyrightText: 2020 ash_admin contributors <https://github.com/ash-project/ash_admin/graphs/contributors>
#
# SPDX-License-Identifier: MIT
defmodule AshAdmin.Test.Components.Resource.DataTableFiltersTest do
  @moduledoc false
  use ExUnit.Case, async: false

  import Phoenix.ConnTest
  import Phoenix.LiveViewTest

  alias AshAdmin.Components.Resource.DataTable.Filters

  @endpoint AshAdmin.Test.Endpoint
  @path "/api/admin?domain=Articles&resource=Article&action_type=read"

  setup do
    for {title, status, tags, channels} <- [
          {"One", :draft, ["vip", "annual"], [:web]},
          {"Two", :in_review, ["vip-trial"], [:app]},
          {"Three", :published, [], [:web, :app]}
        ] do
      Ash.create!(AshAdmin.Test.Article, %{
        title: title,
        status: status,
        tags: tags,
        channels: channels
      })
    end

    {:ok, view, _html} = live(build_conn(), @path)
    render_async(view)
    %{view: view}
  end

  defp filter(view, filters) do
    view
    |> element("form[phx-change=filter_change]")
    |> render_change(%{"filters" => filters})

    render_async(view)
  end

  test "an enum can be filtered by several values", %{view: view} do
    html = filter(view, %{"status" => ["draft", "in_review"]})

    assert html =~ "One"
    assert html =~ "Two"
    refute html =~ "Three"
    assert has_element?(view, "[data-filter-chip=status]", "Draft, In Review")
  end

  test "a list is filtered by any of the values typed or picked", %{view: view} do
    titles = fn -> Enum.filter(~w(One Two Three), &has_element?(view, "tbody td", &1)) end

    assert has_element?(view, "[data-filter=tags] input[data-add-value]")
    filter(view, %{"tags" => ["annual"]})
    assert titles.() == ["One"]
    assert has_element?(view, "[data-typed-values] input[value=annual][checked]")

    filter(view, %{"tags" => ["annual", "vip-trial"]})
    assert titles.() == ["One", "Two"]
    assert has_element?(view, "[data-filter-chip=tags]", "annual, vip-trial")

    # Only whole values match, so "vip" does not find "vip-trial"
    filter(view, %{"tags" => ["vip"]})
    assert titles.() == ["One"]

    refute has_element?(view, "[data-filter=channels] input[data-add-value]")
    filter(view, %{"tags" => [""], "channels" => ["app"]})
    assert titles.() == ["Two", "Three"]
  end

  test "a filter in use moves from the menu to a chip, and back when removed", %{view: view} do
    in_menu = "button[data-filter-label][data-open-filter=status]"
    assert has_element?(view, in_menu)

    filter(view, %{"status" => ["draft"]})
    refute has_element?(view, in_menu)

    view |> element("[data-filter-chip=status] button[phx-click=clear_filter]") |> render_click()
    assert render_async(view) =~ "Three"
    assert has_element?(view, in_menu)
    refute has_element?(view, "[data-filter-chip]")
  end

  test "every value is put in words" do
    date = &%{type: :date_range, value: %{from: &1, to: &2}}
    number = &%{type: :number_range, value: %{min: &1, max: &2}}
    options = [options: [{"A", :a}, {"B", :b}, {"C", :c}]]

    for {filter, words} <- [
          {%{type: :text, value: ""}, ""},
          {%{type: :boolean, value: false}, "No"},
          {number.("5", ""), "≥ 5"},
          {number.("", "9"), "≤ 9"},
          {number.("5", "9"), "5 – 9"},
          {date.("", ""), ""},
          {date.("2026-10-05", ""), "from Oct 5, 2026"},
          {date.("", "2026-10-05"), "until Oct 5, 2026"},
          {date.("2026-10-05", "2026-10-05"), "Oct 5, 2026"},
          {date.("2026-10-05", "2026-11-01"), "Oct 5 – Nov 1, 2026"},
          {date.("2025-12-31", "2026-01-01"), "Dec 31, 2025 – Jan 1, 2026"},
          {%{type: :multi_checkboxes, value: ["a", "b", "c"], options: options}, "A, B +1"}
        ] do
      assert Filters.summary(filter) == words
    end
  end
end
