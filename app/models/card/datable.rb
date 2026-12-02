module Card::Datable
  extend ActiveSupport::Concern

  included do
    scope :dated,   -> { where.not(due_on: nil) }
    scope :undated, -> { where(due_on: nil) }
    scope :due_on_day, ->(day = Date.current) { where(due_on: day) }
    scope :overdue, ->(today = Date.current) { where(due_on: ...today) }
    scope :by_due_date, -> { order(due_on: :asc, id: :asc) }

    after_update :track_due_date_change, if: :saved_change_to_due_on?, unless: :advancing_due_date?
  end

  def dated?
    due_on.present?
  end

  def due_today?(today = Date.current)
    due_on == today
  end

  def overdue?(today = Date.current)
    dated? && due_on.before?(today)
  end

  # Moves the date on without a card_due_date_changed event, for a change that
  # tracks its own (a repeating card done for this time).
  def advance_due_date_to(day)
    @advancing_due_date = true
    update!(due_on: day)
  ensure
    @advancing_due_date = false
  end

  private
    def advancing_due_date?
      @advancing_due_date
    end

    def track_due_date_change
      track_event "due_date_changed", particulars: { old_due_on: due_on_before_last_save&.iso8601, new_due_on: due_on&.iso8601 }
    end
end
