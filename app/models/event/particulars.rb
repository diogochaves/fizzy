module Event::Particulars
  extend ActiveSupport::Concern

  included do
    store_accessor :particulars, :assignee_ids
  end

  def assignees
    @assignees ||= User.where id: assignee_ids
  end

  # The dates a card_due_date_changed event moved between, either of them nil
  # when the date was set for the first time or removed.
  def due_dates
    nested = particulars.dig("particulars") || {}
    nested.values_at("old_due_on", "new_due_on").map { |day| Date.iso8601(day) if day.present? }
  end

  # The day a card_recurred event was done, and the day it is due next.
  def recurrence_dates
    nested = particulars.dig("particulars") || {}
    nested.values_at("completed_on", "next_due_on").map { |day| Date.iso8601(day) if day.present? }
  end

  def api_particulars
    nested = particulars.dig("particulars") || {}

    case action.to_s
    when "card_assigned", "card_unassigned"
      { "assignee_ids" => Array(assignee_ids) }
    when "card_board_changed"
      { "old_board" => nested["old_board"].to_s, "new_board" => nested["new_board"].to_s }
    when "card_title_changed"
      { "old_title" => nested["old_title"].to_s, "new_title" => nested["new_title"].to_s }
    when "card_triaged"
      { "column" => nested["column"].to_s }
    when "card_due_date_changed"
      { "old_due_on" => nested["old_due_on"], "new_due_on" => nested["new_due_on"] }
    when "card_recurred"
      { "completed_on" => nested["completed_on"], "next_due_on" => nested["next_due_on"] }
    else
      {}
    end
  end
end
