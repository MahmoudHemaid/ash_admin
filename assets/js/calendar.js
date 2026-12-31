// SPDX-FileCopyrightText: 2020 ash_admin contributors <https://github.com/ash-project/ash_admin/graphs/contributors>
//
// SPDX-License-Identifier: MIT

// The picker of the date range filter: quick choices, a box for each end, and a calendar. It
// fills in the filter's own date inputs, which are hidden. Dates are ISO strings in UTC, like the
// table shows them, and an empty end means no limit.

const DAY = 86400000;
export const iso = (time) => new Date(time).toISOString().slice(0, 10);
const addDays = (date, days) => iso(Date.parse(date) + days * DAY);
export const monthStart = (date, months = 0) =>
  iso(Date.UTC(+date.slice(0, 4), +date.slice(5, 7) - 1 + months, 1));
const inEnglish = (date, options) =>
  new Date(date).toLocaleDateString("en", { ...options, timeZone: "UTC" });

export function presets(today) {
  return [
    ["Today", today, today],
    ["Last 7 days", addDays(today, -6), today],
    ["Last 30 days", addDays(today, -29), today],
    ["This month", monthStart(today), addDays(monthStart(today, 1), -1)],
    ["Last month", monthStart(today, -1), addDays(monthStart(today), -1)],
    ["Next 30 days", today, addDays(today, 29)],
  ];
}

// The dates in a typed or pasted text, or null if there is something else in it. A time after a
// date is ignored, so a value copied from the table works.
export function parseDates(text) {
  const dates = text.match(/\d{4}-\d{2}-\d{2}/g) || [];
  const real = dates.every((date) => {
    const time = Date.parse(date);
    return !isNaN(time) && iso(time) === date;
  });
  if (!text.trim()) return [];
  return real && dates.length && dates.length < 3 && text.trim().startsWith(dates[0]) ? dates : null;
}

export function element(tag, className, ...children) {
  const el = document.createElement(tag);
  el.className = className;
  el.append(...children);
  if (tag === "button") el.type = "button";
  return el;
}

const hiddenInputs = (root) => root.parentElement.querySelectorAll("input[type=date]");

export function openCalendar(root) {
  const [from, to] = [...hiddenInputs(root)].map((input) => input.value);
  root.boxes = [dateBox(root, 0, "From"), dateBox(root, 1, "To")];
  root.quick = element(
    "div",
    "grid grid-cols-2 sm:flex sm:flex-col gap-0.5 sm:w-28 sm:pr-3 sm:border-r border-slate-200 dark:border-slate-700"
  );
  root.days = element("div", "pt-2");
  root.pick = (day) => pick(root, day);
  root.replaceChildren(
    element(
      "div",
      "flex flex-col sm:flex-row gap-3",
      root.quick,
      element(
        "div",
        "flex-1 min-w-0",
        element("div", "flex items-center gap-2 text-slate-400", root.boxes[0], "–", root.boxes[1]),
        root.days
      )
    )
  );
  setRange(root, from, to, { apply: false });
  // On a phone this would open the keyboard over the calendar
  if (!window.matchMedia("(pointer: coarse)").matches) root.boxes[0].focus();
}

export function clearCalendar(root) {
  if (root.boxes) setRange(root, "", "", { apply: false });
}

function setRange(root, from, to, { apply = true, typing, focus } = {}) {
  root.range = [from, to];
  root.month = monthStart(from || to || iso(Date.now()));
  root.boxes.forEach((box, i) => {
    if (box !== typing) box.value = root.range[i];
    box.removeAttribute("aria-invalid");
  });
  if (apply) {
    const inputs = hiddenInputs(root);
    inputs.forEach((input, i) => (input.value = root.range[i]));
    inputs[1].dispatchEvent(new Event("input", { bubbles: true }));
  }
  draw(root, focus);
}

export const BOX =
  "w-full min-w-0 h-8 px-2 text-sm tabular-nums rounded-md border border-slate-200 dark:border-slate-600 bg-white dark:bg-slate-900 text-slate-900 dark:text-slate-100 placeholder:text-slate-500 dark:placeholder:text-slate-400 focus:ring-0 focus:border-slate-400 aria-[invalid]:border-rose-500 dark:aria-[invalid]:border-rose-400";

function dateBox(root, index, label) {
  const box = element("input", BOX);
  box.type = "text";
  box.placeholder = "YYYY-MM-DD";
  box.autocomplete = "off";
  box.setAttribute("aria-label", label);

  const read = () => {
    const dates = parseDates(box.value);
    if (!dates) return null;
    if (dates.length === 2) return dates.sort();
    const range = [...root.range];
    range[index] = dates[0] || "";
    return range[0] && range[1] && range[0] > range[1] ? null : range;
  };

  box.addEventListener("input", (event) => {
    // It sits in the filter form, but is not a filter itself
    event.stopPropagation();
    const range = read();
    if (!range) return box.toggleAttribute("aria-invalid", box.value.trim().length >= 10);
    const bothTyped = parseDates(box.value).length === 2;
    setRange(root, ...range, { typing: bothTyped ? null : box });
  });
  box.addEventListener("change", (event) => {
    event.stopPropagation();
    if (read()) box.value = root.range[index];
    else box.toggleAttribute("aria-invalid", true);
  });
  return box;
}

// The first day picked starts an open range, the second closes it
function pick(root, day) {
  const [from, to] = root.range;
  const open = from || to;
  if (open && !(from && to)) setRange(root, ...[open, day].sort(), { focus: day });
  else setRange(root, day, "", { focus: day });
}

function draw(root, focus) {
  const [from, to] = root.range;
  const today = iso(Date.now());

  root.quick.replaceChildren(
    ...presets(today).map(([label, first, last]) => {
      const current = first === from && last === to;
      const button = element(
        "button",
        "px-2 py-1.5 text-left text-sm rounded-md whitespace-nowrap hover:bg-slate-100 dark:hover:bg-slate-700 " +
          (current
            ? "font-medium text-slate-900 dark:text-white bg-slate-100 dark:bg-slate-700"
            : "text-slate-600 dark:text-slate-300"),
        label
      );
      button.addEventListener("click", () => {
        setRange(root, first, last);
        [...root.quick.children].find((quick) => quick.textContent === label).focus();
      });
      return button;
    })
  );
  drawMonth(root, focus);
}

const JUMP =
  "h-7 py-0 leading-7 text-sm font-medium rounded-md border-0 bg-transparent text-slate-900 dark:text-slate-100 cursor-pointer hover:bg-slate-100 dark:hover:bg-slate-700 focus:ring-1 focus:ring-inset focus:ring-slate-400";

// They sit in a form, but are not fields of it
function outsideForm(control) {
  for (const type of ["input", "change"]) control.addEventListener(type, (e) => e.stopPropagation());
  return control;
}

function monthSelect(month, jump) {
  const select = element("select", `calendar-jump ${JUMP} pl-1.5 pr-5`);
  select.setAttribute("aria-label", "Month");
  for (let i = 0; i < 12; i++) {
    const date = `${month.slice(0, 4)}-${String(i + 1).padStart(2, "0")}-01`;
    select.append(new Option(inEnglish(date, { month: "long" }), date, false, date === month));
  }
  select.addEventListener("change", () => jump(select.value, "Month"));
  return outsideForm(select);
}

// Goes to a year as soon as all of it is typed
function yearBox(root, month, jump) {
  const box = element("input", `calendar-jump ${JUMP} w-12 px-1.5 tabular-nums`);
  box.type = "number";
  box.min = 1000;
  box.max = 9999;
  box.value = month.slice(0, 4);
  box.setAttribute("aria-label", "Year");
  box.addEventListener("focus", () => box.select());
  box.addEventListener("input", () => {
    if (/^[1-9]\d{3}$/.test(box.value)) jump(box.value + month.slice(4), "Year");
  });
  box.addEventListener("blur", () => (box.value = month.slice(0, 4)));
  box.addEventListener("keydown", (event) => {
    if (event.key !== "Enter") return;
    event.preventDefault();
    event.stopPropagation();
    root.days.querySelector('[data-day][tabindex="0"]').focus();
  });
  return outsideForm(box);
}

// The month `root.month` in `root.days`, with `root.range` marked. A click calls `root.pick`.
export function drawMonth(root, focus) {
  const [from, to] = root.range;
  const today = iso(Date.now());
  const month = root.month;

  const jump = (date, name) => {
    root.month = date;
    drawMonth(root);
    root.days.querySelector(`[aria-label="${name}"]`).focus();
  };
  const arrow = (text, label, months) => {
    const button = element(
      "button",
      "h-7 w-7 rounded-md text-slate-500 dark:text-slate-400 hover:bg-slate-100 dark:hover:bg-slate-700",
      text
    );
    button.setAttribute("aria-label", label);
    button.addEventListener("click", () => jump(monthStart(month, months), label));
    return button;
  };
  const weekdays = ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"].map((day) =>
    element("div", "h-7 leading-7 text-center text-xs text-slate-500 dark:text-slate-400", day)
  );
  const offset = (new Date(month).getUTCDay() + 6) % 7;
  const shown = Array.from({ length: 42 }, (_, i) => addDays(month, i - offset));
  const inMonth = (day) => day.slice(0, 7) === month.slice(0, 7);
  const tabStop = [focus, from, to, today].find((day) => day && inMonth(day)) || month;

  const days = shown.map((day) => {
    const edge = day === from || day === to;
    const inside = from && to && day > from && day < to;
    const look = edge
      ? "rounded-md font-medium bg-slate-800 dark:bg-slate-200 text-white dark:text-slate-900"
      : inside
        ? "bg-slate-100 dark:bg-slate-700 text-slate-900 dark:text-slate-100"
        : "rounded-md hover:bg-slate-100 dark:hover:bg-slate-700 " +
          (inMonth(day) ? "text-slate-700 dark:text-slate-200" : "text-slate-400 dark:text-slate-500");
    const button = element(
      "button",
      "h-8 text-sm tabular-nums focus:outline-none focus-visible:ring-2 focus-visible:ring-inset focus-visible:ring-slate-400 " +
        look +
        (day === today && !edge ? " font-semibold underline underline-offset-4" : ""),
      String(+day.slice(8))
    );
    button.dataset.day = day;
    button.tabIndex = day === tabStop ? 0 : -1;
    button.setAttribute("aria-label", inEnglish(day, { dateStyle: "long" }));
    button.setAttribute("aria-pressed", String(Boolean(edge || inside)));
    button.addEventListener("click", () => root.pick(day));
    button.addEventListener("keydown", (event) => {
      const step = { ArrowLeft: -1, ArrowRight: 1, ArrowUp: -7, ArrowDown: 7 }[event.key];
      if (!step) return;
      event.preventDefault();
      const next = addDays(day, step);
      root.month = monthStart(next);
      drawMonth(root, next);
    });
    return button;
  });

  root.days.replaceChildren(
    element(
      "div",
      "flex items-center justify-between pb-1",
      arrow("‹", "Previous month", -1),
      element("div", "flex items-center gap-0.5", monthSelect(month, jump), yearBox(root, month, jump)),
      arrow("›", "Next month", 1)
    ),
    element("div", "grid grid-cols-7", ...weekdays, ...days)
  );
  if (focus) root.days.querySelector(`[data-day="${focus}"]`)?.focus();
}
