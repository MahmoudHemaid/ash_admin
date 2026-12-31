// SPDX-FileCopyrightText: 2020 ash_admin contributors <https://github.com/ash-project/ash_admin/graphs/contributors>
//
// SPDX-License-Identifier: MIT

import { test } from "node:test";
import assert from "node:assert/strict";
import { withDay, withTime } from "../js/date_picker.js";

test("a new day keeps the time to the last digit", () => {
  assert.equal(withDay("2026-11-05T14:30", "2026-12-31", true), "2026-12-31T14:30");
  assert.equal(withDay("2026-11-05T14:30:05.123", "2026-12-31", true), "2026-12-31T14:30:05.123");
});

test("a day picked in an empty input starts at midnight", () => {
  assert.equal(withDay("", "2026-12-31", true), "2026-12-31T00:00");
});

test("a date input takes the day alone", () => {
  assert.equal(withDay("2026-11-05", "2026-12-31", false), "2026-12-31");
});

test("a new time keeps the day, or starts from today", () => {
  assert.equal(withTime("2026-11-05T14:30", "09:15", "2026-12-31"), "2026-11-05T09:15");
  assert.equal(withTime("", "09:15", "2026-12-31"), "2026-12-31T09:15");
});
