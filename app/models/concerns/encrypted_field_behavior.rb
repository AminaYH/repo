# app/models/concerns/encrypted_field_behavior.rb
module EncryptedFieldBehavior
  extend ActiveSupport::Concern

  included do
    if respond_to?(:encrypted_attributes) && encrypted_attributes.present?
      encrypted_attributes.each do |attr_name|
        define_method "display_#{attr_name}" do |user|
          if user_can_see_encrypted_field? user, attr_name
            public_send attr_name
          else
            "******"
          end
        end
      end
    end
  end

  def user_can_see_encrypted_field? user, _attr_name
    user.editor? && (!respond_to?(:organisation) || organisation == user.organisation)
  end
end
