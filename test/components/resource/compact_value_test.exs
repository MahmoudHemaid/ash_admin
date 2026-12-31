# SPDX-FileCopyrightText: 2020 ash_admin contributors <https://github.com/ash-project/ash_admin/graphs/contributors>
#
# SPDX-License-Identifier: MIT

defmodule AshAdmin.Test.Components.Resource.CompactValueTest do
  @moduledoc false
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [rendered_to_string: 1]

  alias AshAdmin.Components.Resource.Helpers.CompactValue

  defmodule AuthorId do
    @moduledoc false
    use Ash.Type.NewType, subtype_of: :uuid
  end

  defmodule PrefixedId do
    @moduledoc false
    use Ash.Type

    def storage_type(_), do: :uuid
    def cast_input(value, _), do: {:ok, value}
    def cast_stored(value, _), do: {:ok, value}
    def dump_to_native(value, _), do: {:ok, value}
  end

  @id "0f8fad5b-d9cb-469f-a165-70867728950e"

  defp html(type, value, length \\ :short, constraints \\ []) do
    %{type: type, constraints: constraints}
    |> CompactValue.render(value, length)
    |> rendered_to_string()
  end

  test "an id is shortened in a cell, and copied in full" do
    assert html(Ash.Type.UUID, @id) =~ "0f8fad5b…950e"
    assert html(Ash.Type.UUID, @id) =~ ~s(data-copy="#{@id}")
    assert html(Ash.Type.UUID, @id, :full) =~ ">#{@id}</span>"
  end

  test "any text can be copied, however short" do
    for value <- ["a@b.co", Ash.CiString.new("a@b.co")], length <- [:short, :full] do
      assert html(Ash.Type.String, value, length) =~ ~s(data-copy="a@b.co")
    end
  end

  test "ids of a custom type count as ids too" do
    assert html(AuthorId, @id) =~ "0f8fad5b…950e"
    assert html(PrefixedId, "author_01h45ytscbebyvny") =~ ">author_01h45ytscbebyvny</span>"

    assert CompactValue.uuid?(%{type: AuthorId, constraints: []})
    assert CompactValue.uuid?(%{type: PrefixedId, constraints: []})
    refute CompactValue.uuid?(%{type: Ash.Type.String, constraints: []})
    refute CompactValue.uuid?(%{type: {:array, Ash.Type.UUID}, constraints: []})
    refute CompactValue.uuid?(nil)
  end

  test "an enum reads as words, with the raw value at hand" do
    html = html(Ash.Type.Atom, :in_review, :short, one_of: [:in_review])
    assert html =~ "In Review"
    assert html =~ ~s(title="in_review")
  end

  test "an enum is a plain badge, with a color only for the values the resource gives one" do
    status = Ash.Resource.Info.attribute(AshAdmin.Test.Article, :status)
    badge = &(status |> CompactValue.render(&1, :short, &2) |> rendered_to_string())

    assert badge.(:published, AshAdmin.Test.Article) =~ "bg-emerald-500"
    refute badge.(:draft, AshAdmin.Test.Article) =~ "-500"
    refute badge.(:published, nil) =~ "bg-emerald-500"
  end

  test "badge colors must name real attributes, values and colors" do
    verify = fn colors ->
      AshAdmin.Test.Article.spark_dsl_config()
      |> put_in([[:admin], :opts, :badge_colors], colors)
      |> AshAdmin.Resource.Verifiers.VerifyBadgeColors.verify()
    end

    assert verify.(status: [published: :green, draft: :amber]) == :ok

    for {colors, message} <- [
          {[title: [a: :green]], "fixed set of values"},
          {[nope: [a: :green]], "fixed set of values"},
          {[status: [publishd: :green]], "has no values [:publishd]"},
          {[status: [published: :pink]], "Unknown colors [:pink]"}
        ] do
      assert {:error, %Spark.Error.DslError{message: error}} = verify.(colors)
      assert error =~ message
    end
  end

  test "a cell shows the first tags of a list, and a count that lists them all" do
    html = html({:array, Ash.Type.String}, ~w(vip beta trial eu))
    assert html =~ ">vip</span>"
    assert html =~ ">beta</span>"
    refute html =~ ">trial</span>"
    assert html =~ "+2"
    assert html =~ ~s(aria-label="All 4: vip, beta, trial, eu")
    assert html =~ "data-hover-list="

    refute html({:array, Ash.Type.Atom}, [:vip, :beta]) =~ "+"
    assert html({:array, Ash.Type.String}, []) =~ "–"
  end

  test "a map shows what is in it" do
    assert html(Ash.Type.Map, %{"status" => "paused"}) =~
             "{&quot;status&quot;:&quot;paused&quot;}"
  end

  test "other values are left to the default rendering" do
    assert CompactValue.render(%{type: Ash.Type.String, constraints: []}, "", :short) == nil
    assert CompactValue.render(%{type: Ash.Type.Binary, constraints: []}, "abc", :short) == nil
    assert CompactValue.render(%{type: Ash.Type.String, constraints: []}, "a\nb", :full) == nil
    assert CompactValue.render(%{type: Ash.Type.Integer, constraints: []}, 5, :short) == nil
  end
end
