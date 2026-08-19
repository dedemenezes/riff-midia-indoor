require "test_helper"

class ImportPresentationsJobTest < ActiveJob::TestCase
  setup do
    @now = Time.zone.parse("2025-10-02 14:30:00")
    @existing_room = Room.create!(name: "Sala 1", visible: true)
    @existing_talk = Presentation.create!(
      room: @existing_room,
      title: "Old talk",
      start_time: @now,
      end_time: @now + 1.hour,
      active: false
    )
  end

  test "creates a missing room and imports talks instead of aborting" do
    rows = [
      row_for("Sala nova", title: "Imported talk")
    ]

    perform_import(rows)

    new_room = Room.find_by(name: "Sala nova")
    assert_not_nil new_room
    assert_equal ["Imported talk"], new_room.presentations.pluck(:title)
    assert_raises(ActiveRecord::RecordNotFound) { @existing_talk.reload }
  end

  test "does not create rooms or wipe talks when a row is missing required fields" do
    rows = [
      row_for("Sala nova", title: "")
    ]

    perform_import(rows)

    assert_nil Room.find_by(name: "Sala nova")
    assert Presentation.exists?(@existing_talk.id)
  end

  test "reuses an existing room by name" do
    rows = [
      row_for("Sala 1", title: "Replacement")
    ]

    perform_import(rows)

    assert_equal 1, Room.where(name: "Sala 1").count
    assert_equal ["Replacement"], @existing_room.presentations.pluck(:title)
  end

  private

  def row_for(room_name, title:)
    {
      title: title,
      start_time: @now,
      end_time: @now + 45.minutes,
      presenter_name: "Ada",
      category: "Workshops",
      description: "",
      room_id: room_name
    }
  end

  def perform_import(rows)
    job = ImportPresentationsJob.new
    job.define_singleton_method(:scrape_and_parse) { rows }
    job.define_singleton_method(:broadcast_flash) { |*| }
    job.perform
  end
end
