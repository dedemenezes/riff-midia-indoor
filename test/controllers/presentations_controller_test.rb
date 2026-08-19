require "test_helper"

class PresentationsControllerTest < ActionDispatch::IntegrationTest
  setup do
    travel_to Time.zone.parse("2025-10-02 14:30:00")
    @room = Room.create!(name: "Sala 1", visible: true)
  end

  test "index shows the active talk even when another talk is in the time window" do
    Presentation.create!(
      room: @room,
      title: "Only in the time window",
      start_time: 10.minutes.ago,
      end_time: 20.minutes.from_now,
      active: false
    )
    Presentation.create!(
      room: @room,
      title: "Flagged as active",
      start_time: 5.minutes.from_now,
      end_time: 65.minutes.from_now,
      active: true
    )

    get root_path

    assert_response :success
    assert_match "Flagged as active", response.body
    assert_no_match "Only in the time window", response.body
  end

  test "index hides talks from rooms that are not visible" do
    hidden = Room.create!(name: "Sala oculta", visible: false)
    Presentation.create!(
      room: hidden,
      title: "Hidden talk",
      start_time: Time.current,
      end_time: 1.hour.from_now,
      active: true
    )

    get root_path

    assert_response :success
    assert_no_match "Hidden talk", response.body
  end
end
