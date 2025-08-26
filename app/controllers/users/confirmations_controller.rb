# frozen_string_literal: true

class Users::ConfirmationsController < Devise::ConfirmationsController # rubocop:disable Style/ClassAndModuleChildren
  # GET /resource/confirmation/new

  # POST /resource/confirmation

  # GET /resource/confirmation?confirmation_token=abcdef
  # GET /resource/confirmation?confirmation_token=abcdef
  def show
    self.resource = resource_class.confirm_by_token params[:confirmation_token]
    yield resource if block_given?

    if resource.errors.empty? || redirected_by_mailbox?(resource)
      set_flash_message! :notice, :confirmed
      respond_with_navigational(resource) { redirect_to after_confirmation_path_for(resource_name, resource) }
    else
      # TODO: use `error_status` when the default changes to `:unprocessable_entity`.
      respond_with_navigational(resource.errors, status: :unprocessable_entity) { render :new }
    end
  end

  # GET /users/confirmation/password_creation?reset_password_token=abcdef
  def password_creation
  end

  # protected

  # The path used after resending confirmation instructions.
  # def after_resending_confirmation_instructions_path_for(resource_name)
  #   super(resource_name)
  # end

  # The path used after confirmation.
  def after_confirmation_path_for _resource_name, resource
    user = resource
    raw, enc = Devise.token_generator.generate @user.class, :reset_password_token
    user.reset_password_token   = enc
    user.reset_password_sent_at = Time.now.utc
    user.save validate: false

    "/users/confirmation/password_creation?reset_password_token=" + raw
  end

  def redirected_by_mailbox? resource
    resource.errors.count == 1 && resource.errors.first.type.to_s == "already_confirmed" &&
      (Time.zone.now - resource.confirmed_at) < 5 * 60
  end
end
