require "test_helper"

class StaticPresentationsControllerTest < ActionDispatch::IntegrationTest
  test "show returns not found when the record is missing" do
    get static_presentation_path(id: 0)

    assert_response :not_found
  end

  test "show does not crash when the record has no image" do
    static_presentation = StaticPresentation.create!(title: "Still")

    get static_presentation_path(static_presentation)

    assert_response :success
    assert_match "No image attached", response.body
  end
end
