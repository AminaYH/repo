# frozen_string_literal: true

class EncryptApiKeys < ActiveRecord::Migration[7.1]
  def change
    User.find_each { |model| model.update_columns api_token: model.attributes_before_type_cast["api_token"] }
  end
end
