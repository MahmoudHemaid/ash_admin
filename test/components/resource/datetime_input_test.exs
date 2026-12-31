# SPDX-FileCopyrightText: 2020 ash_admin contributors <https://github.com/ash-project/ash_admin/graphs/contributors>
#
# SPDX-License-Identifier: MIT

defmodule AshAdmin.Test.Components.Resource.DatetimeInputTest do
  @moduledoc false
  use ExUnit.Case, async: false

  import Phoenix.ConnTest
  import Phoenix.LiveViewTest

  alias AshAdmin.Components.Resource.Helpers.DatetimeInput

  @endpoint AshAdmin.Test.Endpoint
  @time ~U[2026-11-05 14:30:05.123456Z]

  test "shows a time as exact as the step" do
    assert DatetimeInput.value(@time, "60") == "2026-11-05T14:30"
    assert DatetimeInput.value(@time, "1") == "2026-11-05T14:30:05"
    assert DatetimeInput.value(@time, "0.001") == "2026-11-05T14:30:05.123"
    assert DatetimeInput.value(@time, "any") == "2026-11-05T14:30:05.123"
  end

  test "leaves what is typed, and no value, as they are" do
    assert DatetimeInput.value("2026-11-05T14:3", "60") == "2026-11-05T14:3"
    assert DatetimeInput.value(nil, "60") == nil
  end

  describe "keep_unchanged/2" do
    defp keep(sent, time) do
      form = %{data: %AshAdmin.Test.Post{expires_at: time}, resource: AshAdmin.Test.Post}
      DatetimeInput.keep_unchanged(%{"expires_at" => sent}, form)["expires_at"]
    end

    test "restores the time only when the input still shows it" do
      assert keep("2026-11-05T14:30", @time) == @time
      assert keep("2026-11-05T14:30:00", @time) == @time
      assert keep("2026-11-05T14:31", @time) == "2026-11-05T14:31"
      assert keep("nonsense", @time) == "nonsense"
      assert keep("", @time) == ""
      assert keep("2026-11-05T14:30", nil) == "2026-11-05T14:30"
    end

    test "leaves a field that was not sent out" do
      form = %{data: %AshAdmin.Test.Post{expires_at: @time}, resource: AshAdmin.Test.Post}
      assert DatetimeInput.keep_unchanged(%{"body" => "Hi"}, form) == %{"body" => "Hi"}
    end

    test "has nothing to keep for a new record" do
      params = %{"expires_at" => "2026-11-05T14:30"}
      form = %{data: nil, resource: AshAdmin.Test.Post}
      assert DatetimeInput.keep_unchanged(params, form) == params
    end
  end

  describe "a time more exact than its input shows" do
    setup do
      %{
        post:
          Ash.create!(AshAdmin.Test.Post, %{
            body: "Hi",
            expires_at: ~U[2026-11-05 14:30:05.123456Z]
          })
      }
    end

    defp save(post, form) do
      params = "action_type=update&primary_key=#{AshAdmin.Helpers.encode_primary_key(post)}"
      {:ok, view, _html} = live(build_conn(), "/api/admin?domain=Domain&resource=Post&#{params}")
      assert has_element?(view, "#form_expires_at[value='2026-11-05T14:30']")

      view |> element("#form") |> render_submit(%{"form" => form})
      Ash.get!(AshAdmin.Test.Post, post.id)
    end

    test "is kept when another field is saved", %{post: post} do
      assert %{body: "Changed", expires_at: ~U[2026-11-05 14:30:05.123456Z]} =
               save(post, %{"body" => "Changed", "expires_at" => "2026-11-05T14:30"})
    end

    test "gives way to a new time", %{post: post} do
      assert %{expires_at: ~U[2026-11-05 14:31:00.000000Z]} =
               save(post, %{"expires_at" => "2026-11-05T14:31"})
    end

    test "gives way to none", %{post: post} do
      assert %{expires_at: nil} = save(post, %{"expires_at" => ""})
    end
  end
end
