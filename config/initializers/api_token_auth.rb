# frozen_string_literal: true

Warden::Strategies.add :api_token_strategy do
  # Ignore this method unless header HTTP_AUTHORIZATION is present
  def valid?
    !request.env["HTTP_AUTHORIZATION"].nil?
  end

  # Authenticate as the user that has the given API KEY
  def authenticate!
    auth = request.env["HTTP_AUTHORIZATION"]
    auth.slice! "Bearer "

    User.all.find_each do |user|
      next unless user.api_token == auth

      user.skip_session_limitable = true
      success! user
      return true
    end
    fail! "Le token d'identification fourni est invalide."
  end
end
