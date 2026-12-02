import { Controller } from "@hotwired/stimulus"

// The server renders a due date as a plain day, so a cached card stays right
// from one day to the next. Whether that day is today, tomorrow or already past
// depends on the viewer's clock and timezone, so it's settled here.
const SAVE_DELAY = 700
const LOCALE = "en-US"

export default class extends Controller {
  static values = { day: String, style: { type: String, default: "short" } }
  static classes = [ "today", "overdue" ]
  static targets = [ "label", "form" ]

  #pendingSave = null

  connect() {
    this.refresh()
  }

  disconnect() {
    clearTimeout(this.#pendingSave)
  }

  dayValueChanged() {
    this.refresh()
  }

  pick({ target }) {
    try { target.showPicker() } catch {}
  }

  // Typing into a date field fires a change for every segment and every digit
  // of the year (0002, 0020, 0202, 2026), each one a valid date. So a change
  // only saves once typing pauses, or when the field is left, and never a year
  // that isn't four digits yet. Picking from the calendar is a single change.
  save({ target: { value } }) {
    clearTimeout(this.#pendingSave)

    if (value === "" || Number(value.split("-")[0]) >= 1000) {
      this.#pendingSave = setTimeout(() => this.#submit(), SAVE_DELAY)
    }
  }

  saveNow() {
    if (this.#pendingSave) this.#submit()
  }

  refresh() {
    if (this.dayValue === "") return

    const today = this.#localToday()
    const offset = Math.round((this.#dateFromDay(this.dayValue) - this.#dateFromDay(today)) / 86_400_000)

    this.element.classList.toggle(this.todayClass, offset === 0)
    this.element.classList.toggle(this.overdueClass, offset < 0)

    if (this.hasLabelTarget) {
      if (this.styleValue === "long") {
        this.labelTarget.replaceChildren("Due ", this.#strong(this.#friendlyDay(offset)))
      } else {
        this.labelTarget.textContent = this.#shortLabel(offset)
      }
    }
  }

  #submit() {
    clearTimeout(this.#pendingSave)
    this.#pendingSave = null
    this.formTarget.requestSubmit()
  }

  #shortLabel(offset) {
    if (offset === 0) {
      return "Due today"
    } else if (offset < 0) {
      return `Overdue · ${this.#formattedDay({ month: "short", day: "numeric" })}`
    } else {
      return `Due ${this.#formattedDay({ month: "short", day: "numeric" })}`
    }
  }

  // Plain words for a day near today, the full date further out.
  #friendlyDay(offset) {
    switch (true) {
      case offset === 0:  return "today"
      case offset === 1:  return "tomorrow"
      case offset === -1: return "yesterday"
      case offset > 1 && offset < 7: return this.#formattedDay({ weekday: "long" })
      default: return this.#formattedDay({ month: "long", day: "numeric" })
    }
  }

  #formattedDay(options) {
    const date = this.#dateFromDay(this.dayValue)

    if (!options.weekday && date.getFullYear() !== new Date().getFullYear()) options.year = "numeric"

    return new Intl.DateTimeFormat(LOCALE, options).format(date)
  }

  #strong(text) {
    const strong = document.createElement("strong")
    strong.textContent = text
    return strong
  }

  #dateFromDay(day) {
    const [ year, month, date ] = day.split("-").map(Number)
    return new Date(year, month - 1, date)
  }

  #localToday() {
    const now = new Date()
    const pad = (number) => String(number).padStart(2, "0")

    return `${now.getFullYear()}-${pad(now.getMonth() + 1)}-${pad(now.getDate())}`
  }
}
