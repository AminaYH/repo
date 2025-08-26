# frozen_string_literal: true

json.extract! contact,
              :id,
              :title,
              :first_name,
              :last_name,
              # :phone,
              # :alt_phone,
              # :email,
              :tags,
              :organisation_id,
              :updated_at
json.phone access_restricted(contact, "phone", current_user)
json.alt_phone access_restricted(contact, "alt_phone", current_user)
json.email access_restricted(contact, "email", current_user)
