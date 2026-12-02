require "test_helper"

class Card::DatableTest < ActiveSupport::TestCase
  setup do
    Current.session = sessions(:david)
    @card = cards(:logo)
  end

  test "dated and undated" do
    @card.update! due_on: Date.current

    assert @card.dated?
    assert_includes Card.dated, @card
    assert_not_includes Card.undated, @card
    assert_not cards(:shipping).dated?
  end

  test "due today and overdue" do
    travel_to Date.new(2026, 12, 10) do
      @card.update! due_on: Date.new(2026, 12, 10)
      cards(:shipping).update! due_on: Date.new(2026, 12, 9)

      assert @card.due_today?
      assert_not @card.overdue?
      assert cards(:shipping).overdue?

      assert_equal [ @card ], Card.due_on_day.to_a
      assert_equal [ cards(:shipping) ], Card.overdue.to_a
    end
  end

  test "overdue relative to a given day" do
    @card.update! due_on: Date.new(2026, 12, 10)

    assert @card.overdue?(Date.new(2026, 12, 11))
    assert_not @card.overdue?(Date.new(2026, 12, 10))
    assert @card.due_today?(Date.new(2026, 12, 10))
  end

  test "by due date" do
    @card.update! due_on: Date.new(2026, 12, 12)
    cards(:shipping).update! due_on: Date.new(2026, 12, 10)

    assert_equal [ cards(:shipping), @card ], Card.dated.by_due_date.to_a
  end

  test "changing the due date tracks an event with both dates" do
    @card.update! due_on: Date.new(2026, 12, 10)

    assert_difference -> { Event.where(action: "card_due_date_changed").count }, +1 do
      @card.update! due_on: Date.new(2026, 12, 12)
    end

    event = Event.where(action: "card_due_date_changed").last
    assert_equal [ Date.new(2026, 12, 10), Date.new(2026, 12, 12) ], event.due_dates
    assert_equal({ "old_due_on" => "2026-12-10", "new_due_on" => "2026-12-12" }, event.api_particulars)
  end

  test "saving without changing the due date tracks nothing" do
    @card.update! due_on: Date.new(2026, 12, 10)

    assert_no_difference -> { Event.where(action: "card_due_date_changed").count } do
      @card.update! title: "Another title"
    end
  end
end
