class ImportPresentationsJob < ApplicationJob
  queue_as :default

  def perform
    errors = []

    begin
      presentations_data = scrape_and_parse
      validated_data = validate_presentations(presentations_data, errors)

      if errors.any?
        broadcast_flash(:alert, "Import failed: #{errors.join(', ')}")
        return
      end

      import_count = import_presentations(validated_data)
      broadcast_flash(:notice, "Successfully imported #{import_count} presentations (deleted all previous presentations)")
    rescue => e
      broadcast_flash(:alert, "Import failed: #{e.message}")
      Rails.logger.error "[RAILS::LOGGER::ERROR] ImportPresentationsJob failed: #{e.message}"
    end
  end

  private

  def scrape_and_parse
    scraped_csv_path = Rails.root.join('tmp', 'scraped_presentations.csv')

    # Scrape and generate CSV
    PresentationScraperService.call

    # Parse the CSV
    presentations_data = []
    CSV.foreach(scraped_csv_path, headers: true, header_converters: :symbol) do |row|
      presentations_data << {
        title: row[:title],
        start_time: row[:start_time],
        end_time: row[:end_time],
        presenter_name: row[:presenter_name],
        category: row[:category],
        description: row[:description],
        room_id: row[:room_id]
      }
    end

    presentations_data
  end

  def validate_presentations(presentations_data, errors)
    rooms = Room.all.to_a

    presentations_data.map.with_index do |row, index|
      room_name = row[:room_id].to_s.strip
      row[:room_name] = room_name
      row[:room] = rooms.find { |room| room.name == room_name }

      if row[:title].blank? || row[:start_time].blank? || row[:end_time].blank? || room_name.blank?
        errors << "Row #{index + 1}: [ERROR] Missing required fields"
      end

      row
    end
  end

  def import_presentations(validated_data)
    ActiveRecord::Base.transaction do
      Presentation.destroy_all

      validated_data.each do |data|
        room = data[:room] || Room.find_or_create_by!(name: data[:room_name])
        Presentation.create!(
          title: data[:title],
          start_time: data[:start_time],
          end_time: data[:end_time],
          presenter_name: data[:presenter_name],
          category: data[:category],
          description: data[:description],
          room: room
        )
      end
    end

    Rails.logger.info "[RAILS::LOGGER::INFO] ImportPresentationsJob: Created #{validated_data.count} presentations"
    validated_data.count
  end

  def broadcast_flash(type, message)
    Turbo::StreamsChannel.broadcast_replace_to(
      "flash_messages",
      target: "flash",
      partial: "shared/flashes",
      locals: { type: type, message: message }
    )
  end
end
