require "test_helper"

class RoomTest < ActiveSupport::TestCase
  setup do
    travel_to Time.zone.parse("2025-10-02 14:30:00")
    @room = Room.create!(name: "Sala 1", visible: true)
  end

  test "presentations_for_display prefers the active flag over the time window" do
    in_window = Presentation.create!(
      room: @room,
      title: "Window",
      start_time: 10.minutes.ago,
      end_time: 20.minutes.from_now,
      active: false
    )
    flagged = Presentation.create!(
      room: @room,
      title: "Flagged",
      start_time: 5.minutes.from_now,
      end_time: 65.minutes.from_now,
      active: true
    )

    result = @room.presentations_for_display

    assert_equal [flagged], result
    refute_includes result, in_window
  end

  test "presentations_for_display appends upcoming talks after the active one" do
    current = Presentation.create!(
      room: @room,
      title: "Current",
      start_time: 10.minutes.ago,
      end_time: 20.minutes.from_now,
      active: true
    )
    later = Presentation.create!(
      room: @room,
      title: "Later",
      start_time: 30.minutes.from_now,
      end_time: 90.minutes.from_now,
      active: false
    )

    assert_equal [current, later], @room.presentations_for_display
  end
end
