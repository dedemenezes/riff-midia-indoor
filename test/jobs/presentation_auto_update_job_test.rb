require "test_helper"

class PresentationAutoUpdateJobTest < ActiveJob::TestCase
  setup do
    @room = Room.create!(name: "Sala 1", visible: true)
    travel_to Time.zone.parse("2025-10-02 14:30:00")
  end

  test "activates a presentation that is currently in progress" do
    talk = create_talk!(
      title: "Now playing",
      start_time: 30.minutes.ago,
      end_time: 30.minutes.from_now,
      active: false
    )

    PresentationAutoUpdateJob.perform_now

    assert talk.reload.active?
  end

  test "activates the next upcoming talk when the room has no in-progress talk" do
    talk = create_talk!(
      title: "Later",
      start_time: 20.minutes.from_now,
      end_time: 80.minutes.from_now,
      active: false
    )

    PresentationAutoUpdateJob.perform_now

    assert talk.reload.active?
  end

  test "deactivates an ending talk and activates the next upcoming, not the same talk" do
    ending = create_talk!(
      title: "Ending",
      start_time: 50.minutes.ago,
      end_time: 5.minutes.from_now,
      active: true
    )
    upcoming = create_talk!(
      title: "Next",
      start_time: 10.minutes.from_now,
      end_time: 70.minutes.from_now,
      active: false
    )

    PresentationAutoUpdateJob.perform_now

    refute ending.reload.active?
    assert upcoming.reload.active?
  end

  test "does not reactivate a talk deactivated in the last 10 minutes when nothing follows" do
    ending = create_talk!(
      title: "Ending",
      start_time: 50.minutes.ago,
      end_time: 5.minutes.from_now,
      active: true
    )

    PresentationAutoUpdateJob.perform_now

    refute ending.reload.active?
  end

  private

  def create_talk!(title:, start_time:, end_time:, active:)
    Presentation.create!(
      room: @room,
      title: title,
      start_time: start_time,
      end_time: end_time,
      active: active
    )
  end
end
