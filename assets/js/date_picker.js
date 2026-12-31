// SPDX-FileCopyrightText: 2020 ash_admin contributors <https://github.com/ash-project/ash_admin/graphs/contributors>
//
// SPDX-License-Identifier: MIT

import { BOX, drawMonth, element, iso, monthStart } from "./calendar.js";
import { placePopover, fitPopover } from "./popover.js";

// Changing the day keeps the time as it was, to the last digit, and the other way around
export const withDay = (value, day, hasTime) => (hasTime ? `${day}T${value.slice(11) || "00:00"}` : day);
export const withTime = (value, time, today) => `${value.slice(0, 10) || today}T${time}`;

// What an empty one shows, such as "dd/mm/yyyy", is no placeholder to CSS, so it is marked instead
const markEmpty = (input) => input.toggleAttribute("data-empty", !input.value);

// Replaces the browser's own popup of a date or a date and time input. The input stays the
// browser's, so typing in it, its precision and what the form sends are not touched. Everything is
// in UTC, like the values in the form.
export const DatePicker = {
  mounted() {
    this.input = this.el.querySelector("input");
    this.button = this.el.querySelector("button");
    this.popover = this.el.querySelector("[popover]");
    this.hasTime = this.input.type === "datetime-local";
    this.js().ignoreAttributes(this.popover, "style");
    this.js().ignoreAttributes(this.input, "data-empty");
    this.input.addEventListener("input", () => markEmpty(this.input));
    markEmpty(this.input);

    this.popover.addEventListener("beforetoggle", (e) => e.newState === "open" && this.open());
    this.popover.addEventListener("toggle", (e) => {
      if (e.newState !== "open") return;
      fitPopover(this.popover, this.button);
      this.days.querySelector('[data-day][tabindex="0"]').focus();
    });
    // It sits in the form, but only the input it fills in is a field of it
    for (const type of ["input", "change"]) this.popover.addEventListener(type, (e) => e.stopPropagation());

    this.onScroll = (e) => !this.popover.contains(e.target) && this.popover.hidePopover();
    window.addEventListener("scroll", this.onScroll, true);
  },

  updated() {
    markEmpty(this.input);
  },

  destroyed() {
    window.removeEventListener("scroll", this.onScroll, true);
  },

  open() {
    this.days = element("div", "");
    this.pick = (day) => {
      this.set(withDay(this.input.value, day, this.hasTime), day);
      if (!this.hasTime) this.close();
    };
    this.popover.replaceChildren(this.days, this.footer());
    this.show();
    placePopover(this.popover, this.button);
  },

  close() {
    this.popover.hidePopover();
    this.input.focus();
  },

  set(value, focus) {
    this.input.value = value;
    this.input.dispatchEvent(new Event("input", { bubbles: true }));
    this.show(focus);
  },

  show(focus) {
    const day = this.input.value.slice(0, 10);
    this.range = [day, day];
    this.month = monthStart(day || iso(Date.now()));
    if (this.time) {
      if (this.time !== document.activeElement) this.time.value = this.input.value.slice(11);
      markEmpty(this.time);
    }
    drawMonth(this, focus);
  },

  footer() {
    const button = (label, onClick) => {
      const el = element(
        "button",
        "h-8 px-2 text-sm rounded-md text-slate-600 dark:text-slate-300 hover:bg-slate-100 dark:hover:bg-slate-700",
        label
      );
      el.addEventListener("click", onClick);
      return el;
    };
    const now = () => new Date().toISOString().slice(0, this.input.step < 60 ? 19 : 16);
    const footer = element("div", "mt-2 pt-2 flex items-center gap-1 border-t border-slate-200 dark:border-slate-700");

    if (this.hasTime) {
      this.time = element("input", `${BOX} mr-auto`);
      this.time.type = "time";
      this.time.step = this.input.step;
      this.time.setAttribute("aria-label", "Time, UTC");
      this.time.addEventListener("input", () => {
        if (this.time.value) this.set(withTime(this.input.value, this.time.value, iso(Date.now())));
      });
      this.time.addEventListener("keydown", (e) => {
        if (e.key !== "Enter") return;
        e.preventDefault();
        this.close();
      });
      footer.append(this.time, button("Now", () => this.set(now())));
    } else {
      footer.append(button("Today", () => this.pick(iso(Date.now()))));
    }
    footer.append(button("Clear", () => this.set("")));
    return footer;
  },
};
