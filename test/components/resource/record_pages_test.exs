# SPDX-FileCopyrightText: 2020 ash_admin contributors <https://github.com/ash-project/ash_admin/graphs/contributors>
#
# SPDX-License-Identifier: MIT
defmodule AshAdmin.Test.Components.Resource.RecordPagesTest do
  @moduledoc false
  use ExUnit.Case, async: false

  import Phoenix.ConnTest
  import Phoenix.LiveViewTest

  @endpoint AshAdmin.Test.Endpoint
  @path "/api/admin?domain=Articles&resource=Article"

  setup do
    article = Ash.create!(AshAdmin.Test.Article, %{title: "One", status: :in_review})
    %{pkey: AshAdmin.Helpers.encode_primary_key(article)}
  end

  defp open(params) do
    {:ok, view, _html} = live(build_conn(), @path <> "&" <> params)
    view
  end

  defp texts(view, selector) do
    view
    |> render()
    |> LazyHTML.from_fragment()
    |> LazyHTML.query(selector)
    |> Enum.map(&(&1 |> LazyHTML.text() |> String.trim()))
  end

  test "the id comes first, then the fields in the order they are declared", %{pkey: pkey} do
    view = open("action_type=read&primary_key=#{pkey}")

    assert texts(view, "dt") == [
             "ID",
             "Title",
             "Status",
             "Featured",
             "Tags",
             "Channels",
             "Words",
             "Author ID"
           ]

    assert has_element?(view, "dd", "In Review")
  end

  test "the menu lists the actions without a button of their own, destroying last", %{pkey: pkey} do
    view = open("action_type=read&primary_key=#{pkey}")
    assert texts(view, "#record-actions a") == ["Publish", "Destroy"]

    form = open("action_type=update&action=publish&primary_key=#{pkey}")
    assert has_element?(form, "h2", "Publish One")
    assert has_element?(form, "#form", "There is nothing to fill in")

    form |> form("#form") |> render_submit()
    assert assert_patch(form) =~ "action_type=read"
    assert has_element?(form, "dd", "Published")
  end

  test "versions are linked from their resource instead of listed in the menu", %{pkey: pkey} do
    view = open("action_type=read&primary_key=#{pkey}")

    refute "Article.Version" in texts(view, "#sidebar-desktop nav a")

    assert has_element?(
             view,
             "#sidebar-desktop a[title='History of Article'][href*='resource=Article.Version']"
           )

    assert has_element?(view, "h2", "History")
  end

  test "each label belongs to its input", %{pkey: pkey} do
    view = open("action_type=update&primary_key=#{pkey}")

    for name <- ~w(title status featured words author_id) do
      assert has_element?(view, "label[for=form_#{name}]")
      assert has_element?(view, "[name='form[#{name}]'][id=form_#{name}]")
    end
  end

  test "an error shows next to its field and leaves the record alone", %{pkey: pkey} do
    view = open("action_type=update&primary_key=#{pkey}")
    view |> form("#form", form: %{title: ""}) |> render_submit()

    assert has_element?(view, "[data-field-error]", "is required")
    assert has_element?(view, "[role=alert]", "Title")
  end

  test "a date and time opens our calendar, and hidden inputs have a box of their own" do
    {:ok, view, _html} =
      live(build_conn(), "/api/admin?domain=Domain&resource=Post&action_type=create")

    assert has_element?(view, "[phx-hook=DatePicker] input#form_expires_at[type=datetime-local]")
    assert has_element?(view, "button[popovertarget=form_expires_at-calendar]")

    # More hidden inputs come in as the form is filled in. Beside the fields they would move those,
    # and the browser closes a popover that is moved.
    refute has_element?(view, "#form > div > input[type=hidden]")
  end

  test "a page with outdated assets is told to reload" do
    connect = fn version ->
      {:ok, view, _html} =
        build_conn()
        |> put_connect_params(%{"version" => version})
        |> live(@path <> "&action_type=read")

      view
    end

    assert_push_event(connect.("old"), "ash_admin_outdated", %{})
    refute_push_event(connect.(AshAdmin.Layouts.version()), "ash_admin_outdated", %{}, 50)
  end
end
