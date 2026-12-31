# SPDX-FileCopyrightText: 2020 Zach Daniel
# SPDX-FileCopyrightText: 2020 ash_admin contributors <https://github.com/ash-project/ash_admin/graphs/contributors>
#
# SPDX-License-Identifier: MIT

defmodule AshAdmin.Components.Resource.DataTable do
  @moduledoc false
  use Phoenix.LiveComponent

  import AshAdmin.Helpers
  alias AshAdmin.Components.Resource.DataTable.{Columns, Filters, RowMenu}
  alias AshAdmin.Components.Resource.Table
  alias AshAdmin.Themes.AshAdminTheme
  alias Phoenix.LiveView.JS

  attr :resource, :atom
  attr :domain, :atom
  attr :action, :any
  attr :authorizing, :boolean
  attr :actor, :any
  attr :actor_controls, :boolean, default: false
  attr :url_path, :any
  attr :params, :any
  attr :table, :any, required: true
  attr :tables, :any, required: true
  attr :prefix, :any, required: true
  attr :tenant, :any, required: true
  attr :polymorphic_actions, :any, required: true
  attr :saved_hidden_columns, :map, default: %{}

  def render(assigns) do
    ~H"""
    <div id={"#{@id}-container"} phx-hook="DataTable" class="group/table">
      <div class="pt-4 md:pt-6">
        <div
          :if={@action.arguments != []}
          class="mx-4 md:mx-6 mb-4"
        >
          <div class={AshAdmin.CoreComponents.card_class()}>
            <div>
              <.form
                :let={form}
                :if={@query}
                as={:query}
                for={@query}
                phx-change="validate"
                phx-submit="save"
                phx-target={@myself}
                id="query-form"
              >
                {AshAdmin.Components.Resource.Form.render_attributes(
                  assigns,
                  @resource,
                  @action,
                  form
                )}
                <div class="flex justify-end px-4 py-3 border-t border-slate-200 dark:border-slate-800">
                  <button
                    type="submit"
                    class={AshAdmin.CoreComponents.button_class(:primary)}
                  >
                    Run Query
                  </button>
                </div>
              </.form>
            </div>
          </div>
        </div>

        <div :if={@tables != []} class="mx-4 md:mx-6 mb-4 max-w-xs">
          <AshAdmin.Components.Resource.SelectTable.table
            resource={@resource}
            action={@action}
            on_change="change_table"
            target={@myself}
            table={@table}
            tables={@tables}
            polymorphic_actions={@polymorphic_actions}
          />
        </div>

        <div
          :if={@action.arguments == [] || @params["args"]}
          class="mx-4 md:mx-6"
        >
          <div class={["table-card", AshAdmin.CoreComponents.card_class()]}>
            <div class="relative">
              <%!-- Cinder does not re-render its controls slot when our assigns change, so this sits over it --%>
              <Columns.menu
                :if={@ash_query && @has_toolbar}
                id={"#{@id}-columns"}
                resource={@resource}
                hidden={@hidden_columns}
                target={@myself}
              />
              <Cinder.collection
                :if={@ash_query}
                query={@ash_query}
                actor={@actor}
                tenant={@tenant}
                page_size={@page_size}
                pagination={@pagination_mode}
                show_filters={true}
                click={
                  AshAdmin.Resource.show_action(@resource) &&
                    (&JS.navigate(RowMenu.show_path(&1, assigns)))
                }
                query_opts={[authorize?: @authorizing]}
                theme={AshAdminTheme}
              >
                <:controls :let={controls}>
                  <Filters.toolbar id={@id} controls={controls} resource={@resource} />
                </:controls>

                <:empty :let={context}>
                  <%!-- Stays in the middle of what is visible, however wide the table is --%>
                  <div class="sticky left-1/2 w-fit -translate-x-1/2">
                    {if context.filtered?,
                      do: "No records match your filters.",
                      else: "No records yet."}
                  </div>
                </:empty>

                <!-- Generate columns with simple sortable/filterable configuration -->
                <:col
                  :let={record}
                  :for={field_name <- Columns.ordered(@resource)}
                  field={to_string(field_name)}
                  label={to_name(field_name)}
                  filter={Columns.filter_type(@resource, field_name)}
                  sort={Columns.sortable?(@resource, field_name)}
                  search={Columns.searchable?(@resource, field_name)}
                  class={Columns.class(@resource, field_name, @hidden_columns)}
                >
                  {render_field_value(record, field_name, assigns)}
                </:col>

                <:col
                  :let={record}
                  :if={actions?(@resource)}
                  label=""
                  class="sticky right-0 w-14 [th&]:z-20 [td&]:bg-white dark:[td&]:bg-slate-900 group-hover/row:[td&]:bg-slate-50 dark:group-hover/row:[td&]:bg-slate-800"
                >
                  <RowMenu.row_menu
                    id={"row-menu-#{encode_primary_key(record)}"}
                    record={record}
                    domain={@domain}
                    resource={@resource}
                    table={@table}
                    prefix={@prefix}
                    actor_controls={@actor_controls}
                  />
                </:col>
              </Cinder.collection>
            </div>
          </div>
        </div>
      </div>
    </div>
    """
  end

  def mount(socket) do
    {:ok,
     socket
     |> assign_new(:initialized, fn -> false end)
     |> assign_new(:default, fn -> nil end)
     |> assign_new(:hidden_columns, fn -> [] end)}
  end

  def update(assigns, socket) do
    if assigns[:initialized] do
      {:ok, socket}
    else
      socket = socket |> assign(assigns) |> restore_hidden_columns()
      params = socket.assigns[:params] || %{}
      arguments = params["args"]

      context =
        if table = socket.assigns[:table] do
          %{data_layer: %{table: table}}
        else
          %{}
        end
        |> Map.put(:ash_admin?, true)

      query =
        socket.assigns[:resource]
        |> AshPhoenix.Form.for_read(socket.assigns.action.name,
          as: "query",
          domain: socket.assigns[:domain],
          actor: socket.assigns[:actor],
          tenant: socket.assigns[:tenant],
          authorize?: socket.assigns[:authorizing],
          prepare_source: &load_fields/1,
          context: context
        )

      {query, run_now?} =
        if arguments do
          {Map.put(AshPhoenix.Form.validate(query, arguments), :submitted_once?, true), true}
        else
          {query, socket.assigns.action.arguments == []}
        end

      socket = assign(socket, :query, query)

      # Build the Ash query for Cinder by extracting from the AshPhoenix.Form
      # Only pass the query to Cinder if the form has no validation errors
      socket =
        if run_now? && (socket.assigns[:tables] in [[], nil] || socket.assigns[:table]) do
          ash_query = socket.assigns.query.source

          if ash_query.errors == [] do
            assign(socket, :ash_query, ash_query)
          else
            assign(socket, :ash_query, nil)
          end
        else
          assign(socket, :ash_query, nil)
        end

      {page_size, pagination_mode} = pagination_config(socket.assigns.action)

      socket =
        assign(socket,
          page_size: page_size,
          pagination_mode: pagination_mode,
          has_toolbar:
            AshAdmin.Resource.table_filterable_columns(socket.assigns.resource) != [] ||
              AshAdmin.Resource.table_searchable_columns(socket.assigns.resource) != []
        )

      {:ok,
       socket
       |> assign(:initialized, true)}
    end
  end

  defp load_fields(query) do
    query
    |> Ash.Query.select([])
    |> Ash.Query.load(AshAdmin.Resource.table_columns(query.resource))
  end

  defp pagination_config(action) do
    case action.pagination do
      falsy when falsy in [nil, false] ->
        {nil, nil}

      pagination ->
        page_size = pagination.default_limit || pagination.max_page_size || 100

        pagination_mode =
          if pagination.keyset? && !pagination.offset? do
            :keyset
          else
            :offset
          end

        {page_size, pagination_mode}
    end
  end

  # The browser keeps these, so they can name columns the resource no longer has
  defp restore_hidden_columns(socket) do
    resource = socket.assigns.resource

    saved =
      case socket.assigns[:saved_hidden_columns] do
        %{} = saved -> List.wrap(saved[inspect(resource)])
        _ -> []
      end

    hidden = Enum.filter(AshAdmin.Resource.table_columns(resource), &(to_string(&1) in saved))

    assign(socket, :hidden_columns, hidden)
  end

  defp hide_columns(socket, hidden) do
    socket
    |> assign(:hidden_columns, hidden)
    |> push_event("hidden_columns", %{
      resource: inspect(socket.assigns.resource),
      columns: hidden
    })
  end

  def handle_event("toggle_column", %{"column" => name}, socket) do
    columns = AshAdmin.Resource.table_columns(socket.assigns.resource)
    hidden = socket.assigns.hidden_columns

    case Enum.find(columns, &(to_string(&1) == name)) do
      nil ->
        {:noreply, socket}

      column ->
        hidden = if column in hidden, do: List.delete(hidden, column), else: [column | hidden]
        {:noreply, hide_columns(socket, hidden)}
    end
  end

  def handle_event("toggle_id_columns", _params, socket) do
    ids = Columns.id_columns(socket.assigns.resource)
    hidden = socket.assigns.hidden_columns

    hidden = if ids -- hidden == [], do: hidden -- ids, else: Enum.uniq(ids ++ hidden)

    {:noreply, hide_columns(socket, hidden)}
  end

  def handle_event("validate", %{"query" => query}, socket) do
    query = AshPhoenix.Form.validate(socket.assigns.query, query)

    {:noreply, assign(socket, query: query)}
  end

  def handle_event("save", %{"query" => query_params}, socket) do
    {:noreply,
     push_navigate(
       socket,
       to: self_path(socket.assigns.url_path, socket.assigns.params, %{"args" => query_params})
     )}
  end

  def handle_event("change_table", %{"table" => %{"table" => table}}, socket) do
    {:noreply,
     push_navigate(socket,
       to: self_path(socket.assigns.url_path, socket.assigns.params, %{"table" => table})
     )}
  end

  def handle_event("add_form", %{"path" => path} = params, socket) do
    type =
      case params["type"] do
        "lookup" -> :read
        _ -> :create
      end

    query = AshPhoenix.Form.add_form(socket.assigns.query, path, type: type)

    {:noreply,
     socket
     |> assign(:query, query)}
  end

  def handle_event("remove_form", %{"path" => path}, socket) do
    query = AshPhoenix.Form.remove_form(socket.assigns.query, path)

    {:noreply,
     socket
     |> assign(:query, query)}
  end

  def handle_event("remove_value", %{"path" => path, "field" => field, "index" => index}, socket) do
    query =
      AshPhoenix.Form.update_form(
        socket.assigns.query,
        path,
        &remove_value(&1, field, index)
      )

    {:noreply,
     socket
     |> assign(:query, query)}
  end

  def handle_event("append_value", %{"path" => path, "field" => field}, socket) do
    list =
      AshPhoenix.Form.get_form(socket.assigns.query, path)
      |> AshPhoenix.Form.value(String.to_existing_atom(field))
      |> Kernel.||([])
      |> indexed_list()
      |> append_to_and_map(nil)

    params =
      put_in_creating(
        socket.assigns.query.params || %{},
        Enum.map(
          AshPhoenix.Form.parse_path!(socket.assigns.query, path) ++ [field],
          &to_string/1
        ),
        list
      )

    query = AshPhoenix.Form.validate(socket.assigns.query, params)

    {:noreply,
     socket
     |> assign(:query, query)}
  end

  defp indexed_list(map) when is_map(map) do
    map
    |> Map.keys()
    |> Enum.map(&String.to_integer/1)
    |> Enum.sort()
    |> Enum.map(&map[to_string(&1)])
  rescue
    _ ->
      List.wrap(map)
  end

  defp indexed_list(other), do: List.wrap(other)

  defp append_to_and_map(list, value) do
    list
    |> Enum.concat([value])
    |> Enum.with_index()
    |> Map.new(fn {v, i} ->
      {"#{i}", v}
    end)
  end

  defp put_in_creating(map, [key], value) do
    Map.put(map || %{}, key, value)
  end

  defp put_in_creating(list, [key | rest], value) when is_list(list) do
    List.update_at(list, String.to_integer(key), &put_in_creating(&1, rest, value))
  end

  defp put_in_creating(map, [key | rest], value) do
    map
    |> Kernel.||(%{})
    |> Map.put_new(key, %{})
    |> Map.update!(key, &put_in_creating(&1, rest, value))
  end

  defp remove_value(form, field, index) do
    current_value =
      form
      |> AshPhoenix.Form.value(String.to_existing_atom(field))
      |> case do
        map when is_map(map) ->
          map

        list ->
          list
          |> List.wrap()
          |> Enum.with_index()
          |> Map.new(fn {value, index} ->
            {to_string(index), value}
          end)
      end

    new_value = Map.delete(current_value, index)

    new_value =
      if new_value == %{} do
        nil
      else
        new_value
      end

    new_params = Map.put(form.params, field, new_value)

    AshPhoenix.Form.validate(form, new_params)
  end

  # Field rendering - delegate to existing Table component logic
  defp render_field_value(record, field_name, assigns) do
    attribute = Ash.Resource.Info.field(assigns.resource, field_name)
    format_fields = AshAdmin.Resource.format_fields(assigns.resource)
    show_sensitive_fields = AshAdmin.Resource.show_sensitive_fields(assigns.resource)

    if attribute do
      Table.render_cell(
        assigns.domain,
        record,
        attribute,
        format_fields,
        show_sensitive_fields,
        [actor: assigns.actor, tenant: assigns[:tenant], authorize?: assigns[:authorizing]],
        nil
      )
    else
      "..."
    end
  rescue
    _ ->
      "..."
  end

  defp actions?(resource) do
    AshAdmin.Helpers.primary_action(resource, :update) ||
      AshAdmin.Resource.show_action(resource) ||
      AshAdmin.Resource.actor?(resource) ||
      AshAdmin.Helpers.primary_action(resource, :destroy)
  end
end
