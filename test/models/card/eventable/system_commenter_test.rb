require "test_helper"

class Card::Eventable::SystemCommenterTest < ActiveSupport::TestCase
  setup do
    Current.session = sessions(:david)
    @card = cards(:text)
  end

  test "card_assigned" do
    assert_system_comment "David assigned this to Kevin" do
      @card.toggle_assignment users(:kevin)
    end
  end

  test "card_unassigned" do
    @card.toggle_assignment users(:kevin)
    @card.comments.destroy_all # To skip deduplication logic

    assert_system_comment "David unassigned from Kevin" do
      @card.toggle_assignment users(:kevin)
    end
  end

  test "card_closed" do
    assert_system_comment "Moved to “Done” by David" do
      @card.close
    end
  end

  test "card_title_changed" do
    assert_system_comment "David changed the title from “The text is too small” to “Make text larger”" do
      @card.update! title: "Make text larger"
    end
  end

  test "card_due_date_changed when setting, changing and removing the date" do
    assert_system_comment "David set the due date to December 10th, 2026" do
      @card.update! due_on: Date.new(2026, 12, 10)
    end

    assert_system_comment "David changed the due date from December 10th, 2026 to December 12th, 2026" do
      @card.update! due_on: Date.new(2026, 12, 12)
    end

    assert_system_comment "David removed the due date \\(was December 12th, 2026\\)" do
      @card.update! due_on: nil
    end
  end

  test "card_recurred" do
    @card.update_columns due_on: Date.new(2026, 12, 5), recurrence_unit: "week", recurrence_interval: 1

    travel_to Date.new(2026, 12, 6) do
      assert_system_comment "David did this on December 6th, 2026. Next time: December 13th, 2026." do
        @card.close
      end
    end
  end

  test "escapes html in comment body" do
    users(:david).update! name: "<em>Injected</em>"
    Current.session = sessions(:david)

    assert_difference -> { @card.comments.count }, 1 do
      @card.toggle_assignment users(:kevin)
    end

    comment = @card.comments.last
    html = comment.body.body.to_html
    assert_includes html, "&lt;em&gt;Injected&lt;/em&gt; <strong>assigned</strong> this to Kevin."
    refute_includes html, "<em>Injected</em>"
  end

  test "don't notify on system comments" do
    @card.watch_by(users(:david))

    assert_no_difference -> { Notification.count } do
      @card.toggle_assignment users(:kevin)
    end
  end

  private
    def assert_system_comment(expected_comment)
      assert_difference -> { @card.comments.count }, 1 do
        yield
        comment = @card.comments.last
        assert comment.creator.system?
        assert_match Regexp.new(expected_comment.strip, Regexp::IGNORECASE), comment.body.to_plain_text.strip
      end
    end
end
