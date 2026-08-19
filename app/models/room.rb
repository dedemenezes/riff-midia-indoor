class Room < ApplicationRecord
  has_many :presentations
  validates :name, presence: true
  scope :active, -> { where(visible: true) }

  # Board, Turbo broadcasts, and room screens share this list.
  # "Current" is the `active` flag (set by the auto-update job), not the time window.
  def presentations_for_display(at: Time.current, limit: 2)
    records = presentations.to_a
    current = records.find(&:active?)
    upcoming = records
               .select { |presentation| presentation.start_time.present? && presentation.start_time > at && presentation.id != current&.id }
               .sort_by(&:start_time)

    [current, *upcoming].compact.first(limit)
  end
end
