// SPDX-FileCopyrightText: 2020 ash_admin contributors <https://github.com/ash-project/ash_admin/graphs/contributors>
//
// SPDX-License-Identifier: MIT

import { test, beforeEach } from "node:test";
import assert from "node:assert/strict";
import { DataTable } from "../js/data_table.js";

// Stands in for the few parts of an element the hook uses. `matching` maps selectors to results.
const element = ({ is = [], within = {}, matching = {}, attributes = [], ...rest } = {}) => ({
  dataset: {},
  hidden: false,
  open: true,
  matches: (selector) => is.some((name) => selector.includes(name)),
  closest: (selector) => within[selector] ?? null,
  querySelector: (selector) => [matching[selector]].flat()[0] ?? null,
  querySelectorAll: (selector) => [matching[selector] ?? []].flat(),
  hasAttribute: (name) => attributes.includes(name),
  hidePopover() {
    this.open = false;
  },
  ...rest,
});

const MENU = "[data-popover-menu]";
const event = (target, rest) => {
  const seen = { prevented: false, stopped: false };
  return {
    target,
    seen,
    preventDefault: () => (seen.prevented = true),
    stopPropagation: () => (seen.stopped = true),
    ...rest,
  };
};
const hook = (el = element()) => Object.assign(Object.create(DataTable), { el, keep: () => {} });

let selection;
beforeEach(() => {
  selection = "";
  globalThis.window = { getSelection: () => selection };
});

test("typing in a find box narrows its list and does not reach the filter form", () => {
  const options = ["Draft", "Published"].map((textContent) => element({ textContent }));
  const menu = element({ matching: { "[data-filter-label], [data-option]": options } });
  const input = element({ is: ["[data-find-option]"], within: { [MENU]: menu }, value: " PUB " });

  const typed = event(input);
  hook().find(typed);
  assert.deepEqual(options.map((option) => option.hidden), [true, false]);
  assert.ok(typed.seen.stopped);

  input.value = "";
  hook().find(event(input));
  assert.deepEqual(options.map((option) => option.hidden), [false, false]);
});

test("a filter's own input is left to the filter form", () => {
  const typed = event(element({ is: ["input"] }));
  hook().find(typed);
  assert.ok(!typed.seen.stopped);
});

test("Enter applies a filter and closes it, unless what was typed is invalid", () => {
  const enter = (attributes) => {
    let submitted = false;
    const menu = element();
    const form = { requestSubmit: () => (submitted = true) };
    const pressed = event(element({ is: ["input"], within: { [MENU]: menu }, attributes, form }));
    hook().entered(pressed);
    return { submitted, open: menu.open, prevented: pressed.seen.prevented };
  };
  assert.deepEqual(enter([]), { submitted: true, open: false, prevented: true });
  assert.deepEqual(enter(["aria-invalid"]), { submitted: false, open: true, prevented: true });
});

test("Enter in a find box picks the first match and keeps the list open", () => {
  let picked = false;
  const first = { click: () => (picked = true) };
  const menu = element({ matching: { "[data-option]:not([hidden]) input": first } });
  const input = element({ is: ["input", "[data-find-option]"], within: { [MENU]: menu }, select() {} });
  hook().entered(event(input));
  assert.ok(picked);
  assert.ok(menu.open);
});

test("selecting text in a row does not open the row", () => {
  const click = () => {
    const clicked = event(element({ within: { tbody: element() } }));
    hook().clicked(clicked);
    return clicked.seen.stopped;
  };
  assert.equal(click(), false);
  selection = "some text";
  assert.equal(click(), true);
});

test("scrolling the page closes open menus, scrolling inside a menu does not", () => {
  const menu = element();
  const table = hook(element({ matching: { [`${MENU}:popover-open`]: menu }, contains: () => false }));
  table.scrolled(event(element({ within: { [MENU]: menu } })));
  assert.ok(menu.open);
  table.scrolled(event(element()));
  assert.ok(!menu.open);
});

test("the pinned columns are marked while others are scrolled under them", () => {
  const marks = [];
  const table = hook(element({ contains: () => true, toggleAttribute: (name, on) => marks.push([name, on]) }));
  table.scrolled(event(element({ scrollLeft: 40 })));
  table.scrolled(event(element({ scrollLeft: 0 })));
  assert.deepEqual(marks, [["data-scrolled", true], ["data-scrolled", false]]);
});
