# SPDX-FileCopyrightText: 2020 ash_admin contributors <https://github.com/ash-project/ash_admin/graphs/contributors>
#
# SPDX-License-Identifier: MIT

defmodule AshAdmin.Components.Resource.DataTable.RowMenu do
  @moduledoc false
  # What can be done with a record from its row in the table.
  use Phoenix.Component

  import AshAdmin.CoreComponents,
    only: [icon: 1, menu_class: 0, menu_item_class: 0, menu_item_class: 1, menu_scroll_class: 0]

  import AshAdmin.Helpers

  alias Phoenix.LiveView.JS

  attr :id, :string, required: true
  attr :record, :any, required: true
  attr :domain, :any, required: true
  attr :resource, :any, required: true
  attr :table, :any, required: true
  attr :prefix, :any, required: true
  attr :actor_controls, :boolean, required: true

  def row_menu(assigns) do
    ~H"""
    <%!-- The empty click binding keeps clicks in the menu from also opening the row --%>
    <div class="flex justify-end" phx-click={%JS{}}>
      <button
        type="button"
        popovertarget={@id}
        aria-label="Row actions"
        class="inline-flex items-center justify-center h-8 w-8 rounded-md text-slate-500 dark:text-slate-400 hover:bg-slate-200 dark:hover:bg-slate-700 hover:text-slate-900 dark:hover:text-slate-100 focus:outline-none focus-visible:ring-2 focus-visible:ring-inset focus-visible:ring-slate-400"
      >
        <.icon name="hero-ellipsis-horizontal" class="h-5 w-5" />
      </button>
      <div
        id={@id}
        popover
        data-popover-menu
        class={["w-max min-w-[13rem] max-w-xs p-1.5 font-normal", menu_class(), menu_scroll_class()]}
      >
        <.link
          :if={AshAdmin.Resource.show_action(@resource)}
          navigate={show_path(@record, assigns)}
          class={menu_item_class()}
        >
          View
        </.link>
        <.link
          :for={action <- AshAdmin.Resource.actions_of_type(@resource, :update)}
          navigate={action_path(@record, action, assigns)}
          class={menu_item_class()}
        >
          {to_name(action.name)}
        </.link>
        <button
          :if={@actor_controls && AshAdmin.Resource.actor?(@resource)}
          type="button"
          phx-click="set_actor"
          phx-value-resource={AshAdmin.Resource.name(@resource)}
          phx-value-domain={AshAdmin.Domain.name(@domain)}
          phx-value-pkey={encode_primary_key(@record)}
          popovertarget={@id}
          popovertargetaction="hide"
          class={menu_item_class()}
        >
          Set as actor
        </button>
        <div
          :if={AshAdmin.Resource.actions_of_type(@resource, :destroy) != []}
          class="mt-1.5 pt-1.5 -mx-1.5 px-1.5 border-t border-slate-200 dark:border-slate-700"
        >
          <.link
            :for={action <- AshAdmin.Resource.actions_of_type(@resource, :destroy)}
            navigate={action_path(@record, action, assigns)}
            class={menu_item_class(:danger)}
          >
            {to_name(action.name)}
          </.link>
        </div>
      </div>
    </div>
    """
  end

  def show_path(record, assigns) do
    admin_path(assigns.prefix,
      domain: AshAdmin.Domain.name(assigns.domain),
      resource: AshAdmin.Resource.name(assigns.resource),
      table: assigns.table,
      primary_key: encode_primary_key(record),
      action_type: "read"
    )
  end

  defp action_path(record, action, assigns) do
    admin_path(assigns.prefix,
      domain: AshAdmin.Domain.name(assigns.domain),
      resource: AshAdmin.Resource.name(assigns.resource),
      action_type: action.type,
      action: action.name,
      table: assigns.table,
      primary_key: encode_primary_key(record)
    )
  end
end
