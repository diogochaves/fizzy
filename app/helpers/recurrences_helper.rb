module RecurrencesHelper
  RECURRENCE_CHOICES = [
    [ "Repeat…", "" ],
    [ "Every day", "1 day" ],
    [ "Every week", "1 week" ],
    [ "Every 2 weeks", "2 week" ],
    [ "Every month", "1 month" ],
    [ "Every 3 months", "3 month" ],
    [ "Every 6 months", "6 month" ],
    [ "Every year", "1 year" ]
  ].freeze

  # The usual choices, plus whatever the card already repeats on when it was
  # set to something else (through the API, say).
  def recurrence_options_for(card)
    if card.recurring? && RECURRENCE_CHOICES.none? { |_, value| value == card.recurrence }
      RECURRENCE_CHOICES + [ [ card.recurrence_description.capitalize, card.recurrence ] ]
    else
      RECURRENCE_CHOICES
    end.map { |label, value| value.empty? && card.recurring? ? [ "Doesn't repeat", value ] : [ label, value ] }
  end
end
