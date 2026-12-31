// SPDX-FileCopyrightText: 2020 ash_admin contributors <https://github.com/ash-project/ash_admin/graphs/contributors>
//
// SPDX-License-Identifier: MIT

import { openCalendar, clearCalendar } from "./calendar.js";
import { placePopover, fitPopover } from "./popover.js";

const MENU = "[data-popover-menu]";
const ADD = "[data-add-value]";
const FIND = `[data-find-filter], [data-find-option], ${ADD}`;

// The table scrolls sideways and would clip its menus, so they open as popovers in the top layer
// and are placed against what opened them here.
export const DataTable = {
  mounted() {
    // Attributes set here would be dropped by the next patch
    this.keep = (element, attribute) => this.js().ignoreAttributes(element, attribute);
    this.keep(this.el, "data-scrolled");

    this.el.addEventListener("beforetoggle", (e) => this.placeMenu(e), true);
    this.el.addEventListener("toggle", (e) => this.menuOpened(e), true);
    this.el.addEventListener("click", (e) => this.clicked(e));
    this.el.addEventListener("keydown", (e) => e.key === "Enter" && this.entered(e));
    this.el.addEventListener("input", (e) => this.find(e));
    this.el.addEventListener("change", (e) => this.find(e));
    this.el.addEventListener("mouseover", (e) => this.showCutText(e));

    this.onScroll = (e) => this.scrolled(e);
    window.addEventListener("scroll", this.onScroll, true);
  },

  destroyed() {
    window.removeEventListener("scroll", this.onScroll, true);
  },

  closeMenus() {
    this.el.querySelectorAll(`${MENU}:popover-open`).forEach((menu) => menu.hidePopover());
  },

  placeMenu(event) {
    const menu = event.target;
    if (event.newState !== "open" || !menu.matches(MENU)) return;
    this.keep(menu, "style");
    placePopover(menu, this.openerOf(menu), menu.dataset.filter ? "left" : menu.dataset.align);
  },

  openerOf(menu) {
    return menu.dataset.filter
      ? this.filterOpener || this.el.querySelector("[data-filter-anchor]")
      : menu.previousElementSibling;
  },

  menuOpened(event) {
    const menu = event.target;
    if (event.newState !== "open" || !menu.matches(MENU)) return;

    const calendar = menu.querySelector("[data-calendar]");
    if (calendar) openCalendar(calendar);
    fitPopover(menu, this.openerOf(menu));
    if (calendar) return;

    const find = menu.querySelector(FIND);
    if (find) {
      find.value = "";
      find.dispatchEvent(new Event("input", { bubbles: true }));
      find.focus();
    } else if (menu.dataset.filter) {
      (menu.querySelector("input:checked") || menu.querySelector("input"))?.focus();
    }
  },

  clicked(event) {
    const open = event.target.closest("[data-open-filter]");
    if (open) return this.openFilter(open.dataset.openFilter, open);

    const showAll = event.target.closest("[data-toggle-all-filters]");
    if (showAll) return this.toggleAllFilters(showAll);

    const calendar = event.target.closest("[data-cinder-clear]")?.parentElement.querySelector("[data-calendar]");
    if (calendar) clearCalendar(calendar);

    // Selecting text in a row is not a click on the row
    const inRow = event.target.closest("tbody") && !event.target.closest("a, button");
    if (inRow && window.getSelection().toString()) event.stopPropagation();
  },

  openFilter(name, opener) {
    this.closeMenus();
    const filter = this.el.querySelector(`${MENU}[data-filter="${name}"]`);
    if (!filter) return;
    if (filter.hasAttribute("data-inline") && filter.closest("[data-filters]").hasAttribute("data-all")) {
      return filter.querySelector("input")?.focus();
    }
    // The menu it was picked from is closed by now, so the filter opens at the menu's button
    this.filterOpener = opener?.closest(MENU) ? null : opener?.closest("[data-filter-chip]") || opener;
    filter.showPopover();
  },

  toggleAllFilters(button) {
    const filters = this.el.querySelector("[data-filters]");
    this.closeMenus();
    this.keep(filters, "data-all");
    button.textContent = filters.toggleAttribute("data-all") ? "Hide all filters" : "Show all filters";
  },

  // Puts the value in the form, where the server picks it up and draws it as a badge
  addValue(input) {
    const value = input.value.trim();
    if (!value) return false;
    input.value = "";
    const values = input.closest(MENU).querySelector("[data-typed-values]");
    if ([...values.querySelectorAll("input")].some((input) => input.value === value)) return true;
    const added = document.createElement("input");
    Object.assign(added, { type: "hidden", name: values.dataset.typedValues, value });
    values.append(added);
    added.dispatchEvent(new Event("input", { bubbles: true }));
    return true;
  },

  // The boxes that narrow a list sit in the filter form, but are not filters themselves
  find(event) {
    if (!event.target.matches(FIND)) return;
    event.stopPropagation();
    // Leaving the box adds what was typed, for who does not press Enter
    if (event.target.matches(ADD)) return event.type === "change" && this.addValue(event.target);
    const text = event.target.value.trim().toLowerCase();
    event.target.closest(MENU).querySelectorAll("[data-filter-label], [data-option]").forEach((item) => {
      this.keep(item, "hidden");
      item.hidden = !item.textContent.toLowerCase().includes(text);
    });
  },

  entered(event) {
    const input = event.target;
    const menu = input.closest(MENU);
    if (!menu || !input.matches("input")) return;
    event.preventDefault();

    if (input.matches("[data-find-filter]")) {
      const first = menu.querySelector("[data-filter-label]:not([hidden])");
      if (first) this.openFilter(first.dataset.openFilter, first);
    } else if (input.matches("[data-find-option]")) {
      // Stays open for the next one
      menu.querySelector("[data-option]:not([hidden]) input")?.click();
      input.select();
    } else if (input.matches(ADD)) {
      // Enter on an empty box is done adding
      if (!this.addValue(input)) menu.hidePopover();
    } else if (!input.hasAttribute("aria-invalid")) {
      input.form.requestSubmit();
      menu.hidePopover();
    }
  },

  showCutText(event) {
    const cell = event.target.closest("td");
    if (cell && cell.scrollWidth > cell.clientWidth) cell.title = cell.textContent.trim();
  },

  scrolled(event) {
    if (event.target.closest?.(MENU)) return;
    // Marks the edge of the pinned columns once others slide under them
    if (this.el.contains(event.target)) {
      this.el.toggleAttribute("data-scrolled", event.target.scrollLeft > 0);
    }
    this.closeMenus();
  },
};
