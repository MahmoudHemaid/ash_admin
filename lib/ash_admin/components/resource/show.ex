# SPDX-FileCopyrightText: 2020 Zach Daniel
# SPDX-FileCopyrightText: 2020 ash_admin contributors <https://github.com/ash-project/ash_admin/graphs/contributors>
#
# SPDX-License-Identifier: MIT

defmodule AshAdmin.Components.Resource.Show do
  @moduledoc false
  use Phoenix.LiveComponent

  require Logger

  alias AshAdmin.Components.Resource.{
    Helpers.CompactValue,
    Helpers.FieldLayout,
    Helpers.FormatHelper,
    SensitiveAttribute,
    Table
  }

  alias Phoenix.LiveView.JS

  import AshAdmin.Helpers
  import AshAdmin.CoreComponents

  attr :resource, :any
  attr :record, :any, default: nil
  attr :action_metadata, :map, default: nil
  attr :domain, :any, default: nil
  attr :action, :any
  attr :authorizing, :boolean, default: false
  attr :actor, :any
  attr :actor_controls, :boolean, default: false
  attr :tenant, :any
  attr :table, :any, required: true
  attr :prefix, :any, required: true

  def render(assigns) do
    ~H"""
    <div class="max-w-6xl px-4 md:px-6 py-4 md:py-6 space-y-4">
      <.link
        navigate={
          admin_path(@prefix,
            domain: AshAdmin.Domain.name(@domain),
            resource: AshAdmin.Resource.name(@resource),
            action_type: "read",
            table: @table
          )
        }
        class="inline-flex items-center gap-1.5 text-sm text-slate-500 dark:text-slate-400 hover:text-slate-900 dark:hover:text-slate-100"
      >
        <.icon name="hero-arrow-left" class="h-4 w-4" /> Back to {AshAdmin.Resource.name(@resource)}
      </.link>
      <div
        :if={@action_metadata}
        id="action-metadata"
      >
        {render_action_metadata(assigns, @action_metadata)}
      </div>
      <div class="empty:hidden">
        {render_show(assigns, @record, @resource)}
      </div>
      <div class="empty:hidden">
        {render_calculations(assigns, @record, @resource)}
      </div>
      <div class="empty:hidden">
        {render_relationships(assigns, @record, @resource)}
      </div>
    </div>
    """
  end

  # What the create or update action that led here returned besides the record: a map with a field
  # for each metadata the action declares.
  defp render_action_metadata(assigns, %{action: action, metadata: metadata}) do
    fields = Enum.map(action.metadata, &{&1.name, [type: &1.type, constraints: &1.constraints]})

    assigns =
      assign(assigns, metadata_action: action, metadata: metadata, metadata_fields: fields)

    ~H"""
    <div class={card_class()}>
      <h2 class="px-4 py-3 text-sm font-semibold border-b border-slate-200 dark:border-slate-800">
        {to_name(@metadata_action)}
      </h2>
      <div class="p-4">
        {render_value(assigns, @metadata, Ash.Type.Map, fields: @metadata_fields)}
      </div>
    </div>
    """
  end

  def render_show(assigns, record, resource, title \\ nil, buttons? \\ true) do
    assigns =
      assign(assigns,
        record: record,
        resource: resource,
        title: title,
        buttons: buttons?,
        # render_show is also reached from other components that know nothing of actors
        actor_controls: assigns[:actor_controls] == true
      )

    ~H"""
    <div class={card_class()}>
      <div
        :if={@title || @buttons}
        class="flex flex-wrap items-center justify-between gap-3 px-4 py-3 border-b border-slate-200 dark:border-slate-800"
      >
        <div class="min-w-0">
          <h2 class="truncate text-base font-semibold text-slate-900 dark:text-slate-100">
            {@title || record_title(@record, @resource)}
          </h2>
        </div>
        <div class="flex flex-wrap items-center gap-2">
          <%= if @buttons do %>
            <.link
              :if={update?(@resource)}
              navigate={
                admin_path(@prefix,
                  domain: AshAdmin.Domain.name(@domain),
                  resource: AshAdmin.Resource.name(@resource),
                  action_type: "update",
                  table: @table,
                  primary_key: encode_primary_key(@record)
                )
              }
              class={button_class(:primary)}
            >
              <.icon name="hero-pencil" class="h-4 w-4" /> Update
            </.link>
            <.more_actions
              actions={other_actions(@resource)}
              set_actor={@actor_controls && AshAdmin.Resource.actor?(@resource)}
              record={@record}
              resource={@resource}
              domain={@domain}
              table={@table}
              prefix={@prefix}
            />
          <% end %>
        </div>
      </div>
      {render_attributes(assigns, @record, @resource)}
    </div>
    """
  end

  # The primary key, then the rest in the order the resource declares them
  defp show_attributes(resource) do
    {attributes, flags, bottom_attributes, _} =
      AshAdmin.Components.Resource.Form.attributes(resource, :show)

    names = resource |> Ash.Resource.Info.attributes() |> Enum.map(& &1.name)
    order = Enum.uniq(Ash.Resource.Info.primary_key(resource) ++ names)

    Enum.sort_by(attributes ++ flags ++ bottom_attributes, fn attribute ->
      Enum.find_index(order, &(&1 == attribute.name))
    end)
  end

  attr :actions, :list, required: true
  attr :set_actor, :boolean, required: true
  attr :record, :any, required: true
  attr :resource, :any, required: true
  attr :domain, :any, required: true
  attr :table, :any, required: true
  attr :prefix, :any, required: true

  defp more_actions(assigns) do
    {destroys, updates} = Enum.split_with(assigns.actions, &(&1.type == :destroy))
    assigns = assign(assigns, updates: updates, destroys: destroys)

    ~H"""
    <div :if={@set_actor || @actions != []} class="relative">
      <button
        type="button"
        aria-label="More actions"
        aria-haspopup="true"
        phx-click={JS.toggle(to: "#record-actions")}
        class="inline-flex items-center justify-center h-8 w-8 rounded-md border border-slate-200 dark:border-slate-700 text-slate-600 dark:text-slate-300 hover:bg-slate-50 dark:hover:bg-slate-800 focus:outline-none focus-visible:ring-2 focus-visible:ring-slate-400"
      >
        <.icon name="hero-ellipsis-horizontal" class="h-5 w-5" />
      </button>
      <div
        id="record-actions"
        phx-click-away={JS.hide(to: "#record-actions")}
        phx-window-keydown={JS.hide(to: "#record-actions")}
        phx-key="Escape"
        class={[
          "hidden absolute right-0 top-full z-20 mt-1 w-max min-w-[13rem] max-w-xs p-1.5 rounded-xl border border-slate-200 dark:border-slate-700 bg-white dark:bg-slate-800 shadow-xl shadow-slate-900/10 dark:shadow-black/40",
          menu_scroll_class()
        ]}
      >
        <.link
          :for={action <- @updates}
          navigate={action_path(action, assigns)}
          class={menu_item_class()}
        >
          {to_name(action.name)}
        </.link>
        <button
          :if={@set_actor}
          type="button"
          phx-click={JS.push("set_actor") |> JS.hide(to: "#record-actions")}
          phx-value-resource={AshAdmin.Resource.name(@resource)}
          phx-value-domain={AshAdmin.Domain.name(@domain)}
          phx-value-pkey={encode_primary_key(@record)}
          class={menu_item_class()}
        >
          Set as actor
        </button>
        <div
          :if={@destroys != []}
          class="mt-1.5 pt-1.5 -mx-1.5 px-1.5 border-t border-slate-200 dark:border-slate-700 first:mt-0 first:pt-0 first:border-t-0"
        >
          <.link
            :for={action <- @destroys}
            navigate={action_path(action, assigns)}
            class={menu_item_class(:danger)}
          >
            {to_name(action.name)}
          </.link>
        </div>
      </div>
    </div>
    """
  end

  defp action_path(action, assigns) do
    admin_path(assigns.prefix,
      domain: AshAdmin.Domain.name(assigns.domain),
      resource: AshAdmin.Resource.name(assigns.resource),
      action_type: action.type,
      action: action.name,
      table: assigns.table,
      primary_key: encode_primary_key(assigns.record)
    )
  end

  # All but the update action that the button opens
  defp other_actions(resource) do
    updates = AshAdmin.Resource.actions_of_type(resource, :update)
    default = Enum.find(updates, & &1.primary?) || List.first(updates)

    List.delete(updates, default) ++ AshAdmin.Resource.actions_of_type(resource, :destroy)
  end

  @doc false
  def record_title(record, resource) do
    label_field = AshAdmin.Resource.label_field(resource)

    case label_field && Map.get(record, label_field) do
      label when is_binary(label) and label != "" -> label
      _ -> AshAdmin.Resource.name(resource)
    end
  end

  @spec render_calculations(any(), any(), any()) :: Phoenix.LiveView.Rendered.t()
  def render_calculations(assigns, record, resource) do
    assigns = assign(assigns, record: record, resource: resource)

    ~H"""
    <div
      :for={{calculation, calculation_form} <- @calculations}
      class={[card_class(), "mb-4 last:mb-0"]}
    >
      <div class="p-4 text-sm">
        <div class="font-semibold">{to_name(calculation.name)}</div>
        <div :if={loaded?(@record, calculation.name)}>
          {render_maybe_sensitive_attribute(
            assigns,
            @resource,
            @record,
            calculation
          )}
        </div>
        <div>
          <.form
            :let={form}
            as={calculation.name}
            for={calculation_form}
            phx-change="validate-calculation"
            phx-submit="calculate"
            phx-target={@myself}
            id={"calculation-form-#{calculation.name}"}
          >
            <.input type="hidden" name="calculation" value={calculation.name} />
            {AshAdmin.Components.Resource.Form.render_attributes(
              assigns,
              @resource,
              calculation,
              form
            )}
            <.error :if={is_exception(@calculation_errors[calculation.name])}>
              {Exception.message(@calculation_errors[calculation.name])}
            </.error>
            <.error :if={
              @calculation_errors[calculation.name] &&
                !is_exception(@calculation_errors[calculation.name])
            }>
              {inspect(@calculation_errors[calculation.name])}
            </.error>
            <div class="pt-3 text-right">
              <button
                type="submit"
                class={button_class(:secondary)}
              >
                Calculate
              </button>
            </div>
          </.form>
        </div>
      </div>
    </div>
    """
  end

  # A value of an Ash type: a generic action's result (`AshAdmin.Components.Resource.GenericAction`),
  # or a create or update action's metadata (`AshAdmin.Components.Resource.Form`).
  @doc false
  def render_value(assigns, nil, _, _) do
    ~H"""
    None
    """
  end

  def render_value(assigns, value, {:array, type}, constraints) do
    assigns = assign(assigns, value: value, type: type, constraints: constraints[:items] || [])

    ~H"""
    <%= for inner_value <- List.wrap(@value) do %>
      {render_value(assigns, inner_value, @type, @constraints)}
      <hr />
    <% end %>
    """
  end

  def render_value(assigns, value, type, constraints) do
    assigns = assign(assigns, value: value, type: type)

    cond do
      Ash.Type.NewType.new_type?(type) ->
        inner_type = Ash.Type.NewType.subtype_of(type)
        constraints = Ash.Type.NewType.constraints(type, constraints)
        render_value(assigns, value, inner_type, constraints)

      Ash.Type.embedded_type?(type) ->
        AshAdmin.Components.Resource.Show.render_show(assigns, value, type, nil, false)

      (type == Ash.Type.Struct and
         constraints[:instance_of]) && Ash.Resource.Info.resource?(constraints[:instance_of]) ->
        AshAdmin.Components.Resource.Show.render_show(
          assigns,
          value,
          constraints[:instance_of],
          nil,
          false
        )

      type in [Ash.Type.Map, Ash.Type.Keyword, Ash.Type.Struct] ->
        render_keyed_value(assigns, value, type, constraints)

      type == Ash.Type.Union ->
        case value do
          %Ash.Union{type: type, value: value} ->
            type = constraints[type][:type]
            union_constraints = constraints[type][:constraints] || []

            if type do
              render_value(assigns, value, type, union_constraints)
            else
              raw_value(value)
            end

          value ->
            raw_value(value)
        end

      true ->
        raw_value(value)
    end
  end

  defp raw_value(value) when is_binary(value), do: value

  defp raw_value(nil), do: "None"

  defp raw_value(value) do
    inspect(value)
  end

  defp render_keyed_value(assigns, value, _type, constraints) do
    assigns = assign(assigns, value: value, constraints: constraints)

    if (is_map(value) || Keyword.keyword?(value)) && Keyword.keyword?(constraints[:fields]) do
      ~H"""
      <%= for {key, config} <- @constraints[:fields] do %>
        <div class="block text-sm font-medium text-slate-700 dark:text-slate-300">
          {to_name(key)}
        </div>
        <div>
          {render_value(assigns, get_key(@value, key), config[:type], config[:constraints])}
        </div>
      <% end %>
      """
    else
      raw_value(value)
    end
  end

  defp get_key(value, key) when is_map(value), do: Map.get(value, key)

  defp get_key(value, key) do
    if Keyword.keyword?(value) do
      value[key]
    else
      nil
    end
  end

  defp render_relationships(assigns, _record, resource) do
    assigns = assign(assigns, resource: resource)

    ~H"""
    <div
      :for={relationship <- AshAdmin.Components.Resource.Form.relationships(@resource, :show)}
      class={[card_class(), "mb-4 last:mb-0"]}
    >
      <div class="flex items-center justify-between gap-3 px-4 py-2">
        <h2 class="text-sm font-semibold text-slate-900 dark:text-slate-100">
          {if AshAdmin.Resource.version?(relationship.destination),
            do: "History",
            else: to_name(relationship.name)}
        </h2>
        <button
          :if={!loaded?(@record, relationship.name)}
          phx-click="load"
          phx-target={@myself}
          phx-value-relationship={relationship.name}
          type="button"
          class={button_class(:secondary)}
        >
          Load
        </button>
        <button
          :if={loaded?(@record, relationship.name) && relationship.cardinality == :many}
          phx-click="unload"
          phx-target={@myself}
          phx-value-relationship={relationship.name}
          type="button"
          class={button_class(:secondary)}
        >
          Unload
        </button>
        <.link
          :if={path = related_path(assigns, relationship)}
          navigate={path}
          class={button_class(:secondary)}
        >
          Open
        </.link>
      </div>
      <div
        :if={loaded?(@record, relationship.name)}
        class="border-t border-slate-200 dark:border-slate-800 text-sm"
      >
        {render_relationship_data(assigns, @record, relationship)}
      </div>
    </div>
    """
  end

  # The page of the one record a loaded relationship points to
  defp related_path(assigns, %{cardinality: :one, destination: destination} = relationship) do
    record =
      loaded?(assigns.record, relationship.name) && Map.get(assigns.record, relationship.name)

    if record && AshAdmin.Resource.show_action(destination) do
      domain = relationship.domain || Ash.Resource.Info.domain(destination) || assigns.domain

      admin_path(assigns.prefix,
        domain: AshAdmin.Domain.name(domain),
        resource: AshAdmin.Resource.name(destination),
        table: relationship.context[:data_layer][:table],
        primary_key: encode_primary_key(record),
        action_type: "read"
      )
    end
  end

  defp related_path(_assigns, _relationship), do: nil

  def mount(socket) do
    assign =
      socket
      |> assign_new(:load_errors, fn -> %{} end)
      |> assign_new(:calculation_errors, fn -> %{} end)

    {:ok, assign}
  end

  def update(assigns, socket) do
    socket
    |> assign(assigns)
    |> assign_new(:calculations, fn %{resource: resource} ->
      calculations =
        AshAdmin.Resource.show_calculations(resource)

      resource
      |> Ash.Resource.Info.calculations()
      |> Enum.filter(&(&1.name in calculations))
      |> Enum.sort_by(
        &Enum.find_index(calculations, fn name ->
          name == &1.name
        end)
      )
      |> Enum.map(fn calculation ->
        form =
          AshPhoenix.FilterForm.Arguments.new(%{}, calculation.arguments)
          |> to_form()

        {calculation, form}
      end)
    end)
    |> then(&{:ok, &1})
  end

  defp render_relationship_data(assigns, record, %{
         cardinality: :one,
         name: name,
         destination: destination
       }) do
    case Map.get(record, name) do
      nil ->
        ~H"""
        <div class="px-4 py-3 text-slate-500 dark:text-slate-400">None</div>
        """

      record ->
        assigns =
          assign(assigns,
            record: record,
            name: name,
            destination: destination,
            fields: AshAdmin.Resource.show_relationship_fields(assigns.resource, name)
          )

        ~H"""
        <div>
          {render_attributes(assigns, @record, @destination, @name, @fields)}
        </div>
        """
    end
  end

  defp render_relationship_data(assigns, record, %{
         cardinality: :many,
         name: name,
         destination: destination,
         context: context,
         destination_attribute: destination_attribute,
         domain: destination_domain
       }) do
    data = Map.get(record, name)

    assigns =
      assign(assigns,
        data: data,
        destination: destination,
        destination_domain: destination_domain,
        destination_format_fields: AshAdmin.Resource.format_fields(destination),
        context: context,
        destination_attribute: destination_attribute,
        relationship_name: name,
        fields: AshAdmin.Resource.show_relationship_fields(assigns.resource, name)
      )

    ~H"""
    <div :if={@data == []} class="px-4 py-3 text-slate-500 dark:text-slate-400">
      No records yet.
    </div>
    <div :if={@data != []} class="overflow-x-auto">
      <Table.table
        data={@data}
        resource={@destination}
        attributes={@fields}
        format_fields={@destination_format_fields}
        domain={@destination_domain || Ash.Resource.Info.domain(@destination) || @domain}
        table={@context[:data_layer][:table]}
        prefix={@prefix}
        skip={[@destination_attribute]}
        relationship_name={@relationship_name}
        actor={@actor}
        actor_controls={@actor_controls}
        tenant={@tenant}
        authorizing={@authorizing}
      />
    </div>
    """
  end

  defp render_attributes(
         assigns,
         record,
         resource,
         relationship_name \\ nil,
         fields \\ nil
       ) do
    attributes =
      if fields,
        do: Enum.map(fields, &Ash.Resource.Info.attribute(resource, &1)),
        else: show_attributes(resource)

    assigns =
      assign(assigns,
        record: record,
        resource: resource,
        fields: FieldLayout.place(attributes, resource),
        relationship_name: relationship_name
      )

    ~H"""
    <div class="fields">
      <dl class="text-sm">
        <div
          :for={{attribute, width} <- @fields}
          class={[
            "px-4 py-2.5 border-t border-slate-100 dark:border-slate-800",
            width == :full && "field-full"
          ]}
        >
          <dt class="mb-0.5 text-xs text-slate-500 dark:text-slate-400">
            {to_name(attribute.name)}
          </dt>
          <dd class="min-w-0 break-words text-slate-900 dark:text-slate-100">
            {render_maybe_sensitive_attribute(
              assigns,
              @resource,
              @record,
              attribute,
              @relationship_name
            )}
          </dd>
        </div>
      </dl>
    </div>
    """
  end

  defp render_maybe_sensitive_attribute(
         assigns,
         resource,
         record,
         attribute,
         relationship_name \\ nil
       ) do
    assigns = assign(assigns, attribute: attribute, relationship_name: relationship_name)
    show_sensitive_fields = AshAdmin.Resource.show_sensitive_fields(resource)

    if attribute.sensitive? && not Enum.member?(show_sensitive_fields, attribute.name) do
      ~H"""
      <.live_component
        id={"#{@relationship_name}_#{AshAdmin.Helpers.encode_primary_key(@record)}-#{@attribute.name}"}
        module={SensitiveAttribute}
        value={Map.get(@record, @attribute.name)}
      >
        {render_attribute(assigns, @resource, @record, @attribute, @relationship_name)}
      </.live_component>
      """
    else
      render_attribute(assigns, resource, record, attribute, relationship_name)
    end
  end

  defp render_attribute(assigns, resource, record, attribute, relationship_name, nested? \\ false)

  defp render_attribute(
         assigns,
         resource,
         record,
         %{type: {:array, type}, name: name} = attribute,
         relationship_name,
         nested?
       ) do
    if Map.get(record, name) in [[], nil] do
      CompactValue.render(attribute, nil, :full)
    else
      if type in CompactValue.tag_types() do
        render_tags(assigns, Map.get(record, name))
      else
        render_list(assigns, resource, record, attribute, relationship_name, nested?)
      end
    end
  end

  defp render_attribute(
         assigns,
         resource,
         record,
         %{type: Ash.Type.Struct} = attribute,
         relationship_name,
         nested?
       ) do
    struct_map =
      record
      |> Map.get(attribute.name)
      |> case do
        nil -> nil
        value -> Map.from_struct(value)
      end

    render_attribute(
      assigns,
      resource,
      Map.put(record, attribute.name, struct_map),
      %{attribute | type: Ash.Type.Map},
      relationship_name,
      nested?
    )
  end

  defp render_attribute(
         assigns,
         resource,
         record,
         %{type: {:array, Ash.Type.Map}} = attribute,
         relationship_name,
         nested?
       ) do
    render_attribute(
      assigns,
      resource,
      record,
      %{attribute | type: Ash.Type.Map},
      relationship_name,
      nested?
    )
  end

  defp render_attribute(
         assigns,
         _resource,
         record,
         %{type: Ash.Type.Map} = attribute,
         relationship_name,
         _nested?
       ) do
    encoded = Jason.encode!(Map.get(record, attribute.name))

    assigns =
      assign(assigns,
        record: record,
        attribute: attribute,
        encoded: encoded,
        relationship_name: relationship_name
      )

    ~H"""
    <div
      phx-hook="JsonView"
      data-json={@encoded}
      id={"#{@relationship_name}_#{AshAdmin.Helpers.encode_primary_key(@record)}_#{@attribute.name}_json"}
    />
    """
  rescue
    e ->
      Logger.error("Failed to display value:\n#{Exception.format(:error, e, __STACKTRACE__)}")

      "<display error>"
  end

  defp render_attribute(
         _assigns,
         _resource,
         record,
         %{name: name, type: Ash.Type.Boolean} = attribute,
         _relationship_name,
         _
       ) do
    CompactValue.render(attribute, Map.get(record, name), :full)
  end

  defp render_attribute(
         assigns,
         _resource,
         record,
         %{name: name, type: Ash.Type.Binary},
         _relationship_name,
         _
       ) do
    if Map.get(record, name) do
      ~H"""
      <span class="italic">(binary data)</span>
      """
    else
      "(empty)"
    end
  end

  defp render_attribute(
         assigns,
         resource,
         record,
         %{type: Ash.Type.Union} = attribute,
         relationship_name,
         nested?
       ) do
    case Map.get(record, attribute.name) do
      nil ->
        CompactValue.render(attribute, nil, :full)

      %Ash.Union{type: type, value: value} ->
        config = attribute.constraints[:types][type]
        new_attr = %{attribute | type: config[:type], constraints: config[:constraints]}

        render_attribute(
          assigns,
          resource,
          Map.put(record, attribute.name, value),
          new_attr,
          relationship_name,
          nested?
        )
    end
  end

  defp render_attribute(assigns, resource, record, attribute, relationship_name, nested?) do
    if Ash.Type.NewType.new_type?(attribute.type) do
      constraints = Ash.Type.NewType.constraints(attribute.type, attribute.constraints)
      type = Ash.Type.NewType.subtype_of(attribute.type)
      attribute = %{attribute | type: type, constraints: constraints}
      render_attribute(assigns, resource, record, attribute, relationship_name, nested?)
    else
      if Ash.Type.embedded_type?(attribute.type) do
        if Map.get(record, attribute.name) in [nil, []] do
          CompactValue.render(attribute, nil, :full)
        else
          assigns =
            assign(assigns,
              resource: resource,
              record: record,
              attribute: attribute,
              nested: nested?,
              relationship_name: relationship_name
            )

          ~H"""
          <%= if @nested do %>
            <div class="rounded-md border border-slate-200 dark:border-slate-700">
              {render_attributes(
                assigns,
                Map.get(@record, @attribute.name),
                @attribute.type,
                @relationship_name
              )}
            </div>
          <% else %>
            <div class="rounded-md border border-slate-200 dark:border-slate-700">
              {render_attributes(
                assigns,
                Map.get(@record, @attribute.name),
                @attribute.type,
                @relationship_name
              )}
            </div>
          <% end %>
          """
        end
      else
        assigns =
          assign(assigns,
            resource: resource,
            record: record,
            attribute: attribute,
            nested: nested?
          )

        case attribute.type do
          Ash.Type.String ->
            if Map.get(record, attribute.name) in [nil, ""] do
              CompactValue.render(attribute, nil, :full)
            else
              long? = long_text?(resource, attribute)

              compact =
                !long? && CompactValue.render(attribute, Map.get(record, attribute.name), :full)

              assigns = assign(assigns, :long?, long?)

              compact ||
                ~H"""
                <div
                  class={["whitespace-pre-wrap", @long? && "max-h-96 overflow-y-auto"]}
                  phx-no-format
                >{value!(Map.get(@record, @attribute.name))}</div>
                """
            end

          _ ->
            formats = AshAdmin.Resource.format_fields(resource)
            formatted? = Keyword.has_key?(formats || [], attribute.name)

            (!formatted? &&
               CompactValue.render(attribute, Map.get(record, attribute.name), :full, resource)) ||
              FormatHelper.format_attribute(formats, record, attribute)
        end
      end
    end
  end

  defp render_tags(assigns, values) do
    assigns = assign(assigns, values: List.wrap(values))

    ~H"""
    <div class="flex flex-wrap gap-1.5">
      <span
        :for={value <- @values}
        class={["max-w-full truncate", CompactValue.badge_class()]}
      >
        {value!(value)}
      </span>
    </div>
    """
  end

  defp render_list(assigns, resource, record, attribute, relationship_name, nested?) do
    {:array, type} = attribute.type

    assigns =
      assign(assigns,
        resource: resource,
        record: record,
        type: type,
        name: attribute.name,
        attribute: attribute,
        relationship_name: relationship_name,
        nested: nested?
      )

    ~H"""
    <%= if @nested do %>
      <ul class="space-y-2">
        <li :for={value <- List.wrap(Map.get(@record, @name))}>
          {render_attribute(
            assigns,
            @resource,
            Map.put(@record, @name, value),
            %{@attribute | type: @type},
            @relationship_name,
            true
          )}
        </li>
      </ul>
    <% else %>
      <div>
        <ul class="space-y-2">
          <li :for={value <- List.wrap(Map.get(@record, @name))}>
            {render_attribute(
              assigns,
              @resource,
              Map.put(@record, @name, value),
              %{@attribute | type: @type},
              @relationship_name,
              true
            )}
          </li>
        </ul>
      </div>
    <% end %>
    """
  end

  def handle_event("validate-calculation", %{"calculation" => calculation_name} = params, socket) do
    calculation = Ash.Resource.Info.calculation(socket.assigns.resource, calculation_name)

    arg_form =
      AshPhoenix.FilterForm.Arguments.new(params[calculation_name], calculation.arguments)
      |> to_form()

    show_calculations =
      AshAdmin.Resource.show_calculations(socket.assigns.resource)

    calculations =
      socket.assigns.calculations
      |> Map.new()
      |> Map.put(calculation, arg_form)
      |> Enum.sort_by(fn {calc, _form} ->
        Enum.find_index(show_calculations, fn name ->
          name == calc.name
        end)
      end)

    {:noreply, assign(socket, :calculations, calculations)}
  end

  def handle_event("calculate", %{"calculation" => calculation} = event, socket) do
    record = socket.assigns.record
    domain = socket.assigns.domain

    # Resolve the calculation by matching known calculations by name, and map
    # each submitted argument key to a *declared* argument. Client-supplied keys
    # are never passed to String.to_atom/1, which would mint an atom per unique
    # key and exhaust the atom table (a whole-node DoS).
    calculation =
      Enum.find(
        Ash.Resource.Info.calculations(record.__struct__),
        &(to_string(&1.name) == calculation)
      )

    if calculation do
      arguments =
        event
        |> Map.get(to_string(calculation.name), [])
        |> Enum.flat_map(fn {attr, value} ->
          case Enum.find(calculation.arguments, &(to_string(&1.name) == attr)) do
            nil -> []
            arg -> [{arg.name, value}]
          end
        end)
        |> Enum.reject(fn {_, v} -> v in ["", nil] end)

      case Ash.load(
             record,
             [{calculation.name, arguments}],
             domain: domain,
             actor: socket.assigns[:actor],
             authorize?: socket.assigns[:authorizing]
           ) do
        {:ok, loaded} ->
          {:noreply, assign(socket, record: loaded)}

        {:error, errors} ->
          {:noreply,
           assign(socket,
             calculation_errors:
               Map.put(socket.assigns.calculation_errors, calculation.name, errors)
           )}
      end
    else
      {:noreply, socket}
    end
  end

  def handle_event("load", %{"relationship" => relationship}, socket) do
    record = socket.assigns.record
    domain = socket.assigns.domain
    relationship = String.to_existing_atom(relationship)

    case Ash.load(
           record,
           relationship,
           domain: domain,
           actor: socket.assigns[:actor],
           authorize?: socket.assigns[:authorizing]
         ) do
      {:ok, loaded} ->
        {:noreply, assign(socket, record: loaded)}

      {:error, errors} ->
        {:noreply,
         assign(socket, load_errors: Map.put(socket.assigns.load_errors, relationship, errors))}
    end
  end

  def handle_event("unload", %{"relationship" => relationship}, socket) do
    record = socket.assigns.record
    relationship = String.to_existing_atom(relationship)

    unloaded = Map.put(record, relationship, Map.get(record.__struct__.__struct__, relationship))

    {:noreply, assign(socket, record: unloaded)}
  end

  # TODO
  # def handle_event("union-type-changed", %{"_target" => path} = params, socket) do
  # new_type = get_in(params, path)
  # # The last part of the path in this case is the field name
  # path =
  #   socket.assigns.form
  #   |> AshPhoenix.Form.parse_path!(:lists.droplast(path))
  #
  # new_union_types = (socket.assigns[:union_types] || %{}) |> Map.put(path, new_type)
  #
  # if AshPhoenix.Form.has_form?(socket.assigns.form, path) do
  #   nested_form = AshPhoenix.Form.get_form(socket.assigns.form, path)
  #
  #   form =
  #     socket.assigns.form
  #     |> AshPhoenix.Form.remove_form(path)
  #     |> AshPhoenix.Form.add_form(path,
  #       params: %{"_new_union_type" => new_type, "_union_type" => new_type},
  #       type: nested_form.type
  #     )
  #
  #   {:noreply, assign(socket, form: form, union_types: new_union_types)}
  # else
  #   {:noreply, assign(socket, union_types: new_union_types)}
  # end
  # end

  def handle_event(event, %{"path" => path, "field" => field} = params, socket)
      when event in ["add_form", "append_value"] do
    to_append =
      case params["union-type"] do
        nil -> nil
        value when value != "" -> %{"_union_type" => value}
        _ -> nil
      end

    [calc_name | decoded_path] =
      path
      |> Plug.Conn.Query.decode()
      |> decoded_to_list()

    path_to_params = decoded_path ++ [field]

    calculation = Ash.Resource.Info.calculation(socket.assigns.resource, calc_name)

    keyed_calculations = Map.new(socket.assigns.calculations)
    current_params = keyed_calculations[calculation].params

    new_params =
      case get_in(current_params, path_to_params) do
        nil ->
          put_in(current_params, path_to_params, %{"0" => to_append})

        values ->
          to_place =
            values
            |> Map.keys()
            |> Enum.filter(&String.match?(&1, ~r/[[:digit]]/))
            |> Enum.map(&String.to_integer/1)
            |> case do
              [] -> "0"
              keys -> to_string(Enum.max(keys) + 1)
            end

          put_in(current_params, path_to_params ++ [to_place], to_append)
      end

    arg_form =
      AshPhoenix.FilterForm.Arguments.new(new_params, calculation.arguments)
      |> to_form()

    show_calculations =
      AshAdmin.Resource.show_calculations(socket.assigns.resource)

    calculations =
      socket.assigns.calculations
      |> Map.new()
      |> Map.put(calculation, arg_form)
      |> Enum.sort_by(fn {calc, _form} ->
        Enum.find_index(show_calculations, fn name ->
          name == calc.name
        end)
      end)

    {:noreply, assign(socket, :calculations, calculations)}
  end

  def handle_event(event, %{"path" => path} = params, socket)
      when event in ["remove_form", "remove_value"] do
    [calc_name | decoded_path] =
      path
      |> Plug.Conn.Query.decode()
      |> decoded_to_list()

    decoded_path =
      if event == "remove_form" do
        decoded_path
      else
        decoded_path ++ [params["field"], params["index"]]
      end

    calculation = Ash.Resource.Info.calculation(socket.assigns.resource, calc_name)

    keyed_calculations = Map.new(socket.assigns.calculations)
    current_params = keyed_calculations[calculation].params
    new_params = pop_in(current_params, decoded_path) |> elem(1)

    arg_form =
      AshPhoenix.FilterForm.Arguments.new(new_params, calculation.arguments)
      |> to_form()

    show_calculations =
      AshAdmin.Resource.show_calculations(socket.assigns.resource)

    calculations =
      socket.assigns.calculations
      |> Map.new()
      |> Map.put(calculation, arg_form)
      |> Enum.sort_by(fn {calc, _form} ->
        Enum.find_index(show_calculations, fn name ->
          name == calc.name
        end)
      end)

    {:noreply, assign(socket, :calculations, calculations)}
  end

  defp loaded?(record, relationship) do
    case Map.get(record, relationship) do
      %Ash.NotLoaded{} -> false
      _ -> true
    end
  end

  defp value!(%{
         __struct__: Postgrex.Range,
         lower: lower,
         upper: upper,
         lower_inclusive: lower_inclusive,
         upper_inclusive: upper_inclusive
       }) do
    lower_str =
      case lower do
        :unbound -> "-∞"
        %DateTime{} = dt -> DateTime.to_string(dt)
        other -> inspect(other)
      end

    upper_str =
      case upper do
        :unbound -> "+∞"
        %DateTime{} = dt -> DateTime.to_string(dt)
        other -> inspect(other)
      end

    lower_bracket = if lower_inclusive, do: "[", else: "("
    upper_bracket = if upper_inclusive, do: "]", else: ")"

    "#{lower_bracket}#{lower_str}, #{upper_str}#{upper_bracket}"
  end

  defp value!(value) do
    if is_binary(value) and !String.valid?(value) do
      "<binary data>"
    else
      data = Phoenix.HTML.Safe.to_iodata(value)
      {:safe, data}
    end
  rescue
    e ->
      Logger.debug("Failed to display value:\n#{Exception.format(:error, e, __STACKTRACE__)}")
      "<display error>"
  end

  defp long_text?(resource, attribute) do
    case AshAdmin.Resource.field(resource, attribute.name) do
      %{type: :long_text} ->
        true

      _ ->
        false
    end
  end

  defp update?(resource), do: AshAdmin.Resource.actions_of_type(resource, :update) != []

  defp decoded_to_list(""), do: []

  defp decoded_to_list(value) do
    {key, rest} = Enum.at(value, 0)

    [key | decoded_to_list(rest)]
  end
end
