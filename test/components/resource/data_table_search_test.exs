# SPDX-FileCopyrightText: 2020 ash_admin contributors <https://github.com/ash-project/ash_admin/graphs/contributors>
#
# SPDX-License-Identifier: MIT

defmodule AshAdmin.Test.Components.Resource.DataTableSearchTest do
  use ExUnit.Case, async: false

  import Phoenix.ConnTest
  import Phoenix.LiveViewTest

  @endpoint AshAdmin.Test.Endpoint

  setup do
    Ash.create!(AshAdmin.Test.Blog, %{body: "Apple pie"})
    Ash.create!(AshAdmin.Test.Blog, %{body: "Banana bread"})

    %{conn: build_conn()}
  end

  test "the search box filters rows on the searchable columns", %{conn: conn} do
    {:ok, view, _html} = live(conn, "/api/admin?domain=Domain&resource=Blog&action_type=read")

    html = render_async(view)
    assert html =~ "Apple pie"
    assert html =~ "Banana bread"
    assert html =~ ~s(name="search")

    view
    |> element("form[phx-change=filter_change]")
    |> render_change(%{"search" => "banana"})

    html = render_async(view)
    refute html =~ "Apple pie"
    assert html =~ "Banana bread"
  end

  test "a table without searchable columns has no search box", %{conn: conn} do
    {:ok, view, _html} =
      live(conn, "/api/admin?domain=ManyToMany&resource=Profile&action_type=read")

    refute render_async(view) =~ ~s(name="search")
  end

  test "hiding a column keeps it available in the columns menu", %{conn: conn} do
    {:ok, view, _html} = live(conn, "/api/admin?domain=Domain&resource=Blog&action_type=read")
    render_async(view)

    toggle = "button[phx-click=toggle_column][phx-value-column=id]"
    assert has_element?(view, toggle <> "[aria-checked=true]")

    view |> element(toggle) |> render_click()

    assert has_element?(view, toggle <> "[aria-checked=false]")
    assert has_element?(view, "th.hidden", "ID")
    assert_push_event(view, "hidden_columns", %{resource: resource, columns: [:id]})

    {:ok, view, _html} =
      conn
      |> put_connect_params(%{"hidden_columns" => %{resource => ["id", "gone"]}})
      |> live("/api/admin?domain=Domain&resource=Blog&action_type=read")

    render_async(view)
    assert has_element?(view, "th.hidden", "ID")
    refute has_element?(view, "th.hidden", "Body")
    assert has_element?(view, "button[popovertarget]", "hidden")
  end
end
