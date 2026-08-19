require "test_helper"

class PresentationsPreviewTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    travel_to Time.zone.parse("2025-10-02 14:30:00")
    @room = Room.create!(name: "Sala 1", visible: false)
    @talk = Presentation.create!(
      room: @room,
      title: "Embargoed talk",
      start_time: 30.minutes.ago,
      end_time: 30.minutes.from_now,
      active: true
    )
    @preview_path = root_path(preview_ids: @talk.id.to_s)
  end

  test "preview ids require sign in" do
    get @preview_path

    assert_redirected_to new_user_session_path
  end

  test "preview ids are forbidden for a signed-in non-admin" do
    sign_in User.create!(email: "user@example.com", password: "password123", admin: false)

    get @preview_path

    assert_response :forbidden
    assert_no_match "Embargoed talk", response.body
  end

  test "an admin can preview talks from hidden rooms" do
    sign_in User.create!(email: "admin@example.com", password: "password123", admin: true)

    get @preview_path

    assert_response :success
    assert_match "Embargoed talk", response.body
  end

  test "the public board still loads without authentication" do
    visible_room = Room.create!(name: "Sala 2", visible: true)
    Presentation.create!(
      room: visible_room,
      title: "Public talk",
      start_time: 30.minutes.ago,
      end_time: 30.minutes.from_now,
      active: true
    )

    get root_path

    assert_response :success
    assert_match "Public talk", response.body
    assert_no_match "Embargoed talk", response.body
  end
end
