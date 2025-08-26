# app/services/placemark_service.rb
# frozen_string_literal: true

class PlacemarkService
  THRESHOLD = 0.0001

  def self.create_or_find_placemark lat:, lng:, document_id:, user:, organisation_id:
    latitude = lat.to_f
    longitude = lng.to_f

    placemark = Placemark.where(user: user)
                         .find_by(
                           latitude: (latitude - THRESHOLD)..(latitude + THRESHOLD),
                           longitude: (longitude - THRESHOLD)..(longitude + THRESHOLD)
                         )

    unless placemark
      organisation_id = nil unless user.superadmin?
      placemark = Placemark.new(latitude:, longitude:, user:, organisation_id:)
      placemark.organisation ||= user.organisation
      placemark.save!
    end

    if document_id.present?
      document = Document.find_by id: document_id
      document.update! placemark: placemark if document
    end

    placemark.reload
  end

  def self.serialize_placemark placemark
    {
      id: placemark.id,
      latitude: placemark.latitude,
      longitude: placemark.longitude,
      user_id: placemark.user_id,
      created_at: placemark.created_at,
      updated_at: placemark.updated_at,
      documents: placemark.documents.map do |doc|
        {
          id: doc.id,
          placemark_id: doc.placemark_id,
          title: doc.title,
          url: Rails.application.routes.url_helpers.url_for(doc.file),
          preview_url: doc.preview_url,
          created_at: doc.created_at
        }
      end
    }
  end
end
