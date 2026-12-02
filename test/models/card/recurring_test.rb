require "test_helper"

class Card::RecurringTest < ActiveSupport::TestCase
  setup do
    Current.session = sessions(:david)
    @card = cards(:logo)
    @card.update! due_on: Date.new(2026, 12, 5)
  end

  test "a dated card repeats on a unit and interval" do
    @card.update! recurrence: "6 month"

    assert @card.recurring?
    assert_equal "month", @card.recurrence_unit
    assert_equal 6, @card.recurrence_interval
    assert_equal "6 month", @card.recurrence
    assert_equal "every 6 months", @card.recurrence_description
    assert_includes Card.recurring, @card
  end

  test "an interval defaults to one" do
    @card.update! recurrence_unit: "week"

    assert_equal 1, @card.recurrence_interval
    assert_equal "every week", @card.recurrence_description
  end

  test "a blank recurrence stops repeating" do
    @card.update! recurrence: "1 week"
    @card.update! recurrence: ""

    assert_not @card.recurring?
    assert_nil @card.recurrence_interval
  end

  test "unknown units are refused" do
    assert_not @card.update(recurrence: "2 fortnight")
  end

  test "removing the due date stops repeating" do
    @card.update! recurrence: "1 week"
    @card.update! due_on: nil

    assert_not @card.reload.recurring?
  end

  test "an undated card can't repeat" do
    cards(:shipping).update! recurrence: "1 week"

    assert_not cards(:shipping).reload.recurring?
  end

  test "closing a repeating card moves its date on from the day it was done" do
    @card.update! recurrence: "1 week"

    travel_to Date.new(2026, 12, 6) do
      assert_difference -> { Event.where(action: "card_recurred").count }, +1 do
        assert_no_difference -> { Event.where(action: "card_due_date_changed").count } do
          @card.close
        end
      end
    end

    assert_not @card.reload.closed?
    assert_equal Date.new(2026, 12, 13), @card.due_on

    event = Event.where(action: "card_recurred").last
    assert_equal [ Date.new(2026, 12, 6), Date.new(2026, 12, 13) ], event.recurrence_dates
    assert_equal({ "completed_on" => "2026-12-06", "next_due_on" => "2026-12-13" }, event.api_particulars)
  end

  test "months advance by calendar month" do
    @card.update! recurrence: "6 month"

    travel_to Date.new(2026, 12, 31) do
      @card.close
    end

    assert_equal Date.new(2027, 6, 30), @card.reload.due_on
  end

  test "closing a repeating card brings it back from Not Now" do
    @card.update! recurrence: "1 day"
    @card.postpone

    @card.close

    assert_not @card.reload.postponed?
    assert_not @card.closed?
  end

  test "closing a card that doesn't repeat closes it" do
    @card.close

    assert @card.reload.closed?
    assert_equal Date.new(2026, 12, 5), @card.due_on
  end
end
