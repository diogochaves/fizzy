module Card::Recurring
  extend ActiveSupport::Concern

  RECURRENCE_UNITS = %w[ day week month year ].freeze

  # A card that repeats is never done for good: closing it records that this
  # time is done and moves its date on, counted from the day it was done.
  # Prepended, since Closeable comes first among Card's concerns and would win.
  module Completion
    def close(user: Current.user)
      if recurring? && !closed?
        complete_occurrence(user: user)
      else
        super
      end
    end
  end

  included do
    prepend Completion

    normalizes :recurrence_unit, with: ->(unit) { unit.presence }

    before_validation :forget_recurrence, unless: :dated?
    before_validation -> { self.recurrence_interval ||= 1 }, if: :recurring?

    validates :recurrence_unit, inclusion: { in: RECURRENCE_UNITS }, allow_nil: true
    validates :recurrence_interval, numericality: { only_integer: true, greater_than: 0 }, if: :recurring?

    scope :recurring, -> { where.not(recurrence_unit: nil) }
  end

  def recurring?
    recurrence_unit.present?
  end

  # "6 month" or blank, as a single form field sends it.
  def recurrence=(value)
    interval, unit = value.to_s.split
    self.recurrence_unit = unit
    self.recurrence_interval = (interval.to_i if unit)
  end

  def recurrence
    "#{recurrence_interval} #{recurrence_unit}" if recurring?
  end

  def recurrence_description
    if recurrence_interval == 1
      "every #{recurrence_unit}"
    else
      "every #{recurrence_interval} #{recurrence_unit.pluralize}"
    end
  end

  def next_due_on(from: Date.current)
    from.advance(recurrence_unit.pluralize.to_sym => recurrence_interval)
  end

  private
    def complete_occurrence(user:)
      completed_on, next_on = Date.current, next_due_on

      transaction do
        not_now&.destroy
        advance_due_date_to next_on
        track_event :recurred, creator: user, particulars: { completed_on: completed_on.iso8601, next_due_on: next_on.iso8601 }
      end
    end

    def forget_recurrence
      self.recurrence_unit = nil
      self.recurrence_interval = nil
    end
end
