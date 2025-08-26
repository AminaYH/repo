# frozen_string_literal: true

class SamlFailedAuthCallback
  def handle response, strategy
    ::Rails.logger.warn "There was an error trying to log in the SAML user '#{response.name_id}'"
    strategy.redirect! "/users/sign_in?error=samlerror"
  end
end

Devise.setup do |config|
  if Settings.saml_authenticatable
    require "saml/attribute_map_resolver"

    # ==> Configuration for :saml_authenticatable
    # https://github.com/apokalipto/devise_saml_authenticatable

    # Create user if the user does not exist. (Default is false)
    # Can also accept a proc, for ex:
    # Devise.saml_create_user = Proc.new do |model_class, saml_response, auth_value|
    #  model_class == Admin
    # end
    config.saml_create_user = ENV.fetch "SAML_CREATE_USER", false

    # Update the attributes of the user after a successful login. (Default is false)
    # Can also accept a proc, for ex:
    # Devise.saml_update_user = Proc.new do |model_class, saml_response, auth_value|
    #  model_class == Admin
    # end
    config.saml_update_user = ActiveModel::Type::Boolean.new.cast ENV.fetch("SAML_UPDATE_USER", true)

    # Lambda that is called to resolve the saml_response and auth_value into the correct user object.
    # Receives a copy of the ActiveRecord::Model, saml_response and auth_value. Is expected to return
    # one instance of the provided model that is the matched account, or nil if none exists.
    # config.saml_resource_locator = -> (model, saml_response, auth_value) {
    #   model.find_by(Devise.saml_default_user_key => auth_value)
    # }

    # Set the default user key. The user will be looked up by this key. Make
    # sure that the Authentication Response includes the attribute.
    config.saml_default_user_key = :email

    # Optional. This stores the session index defined by the IDP during login.  If provided it will be used as a salt
    # for the user's session to facilitate an IDP initiated logout request.
    config.saml_session_index_key = :session_index

    # You can set this value to use Subject or SAML assertion as info to which email will be compared.
    # If you don't set it then email will be extracted from SAML assertion attributes.
    # config.saml_use_subject = true

    # You can implement IdP settings with the options to support multiple IdPs and use the request object by setting this value to the name of a class that implements a ::settings method
    # which takes an IdP entity id and a request object as arguments and returns a hash of idp settings for the corresponding IdP.
    # config.idp_settings_adapter = "MyIdPSettingsAdapter"

    # You provide you own method to find the idp_entity_id in a SAML message in the case of multiple IdPs
    # by setting this to the name of a custom reader class, or use the default.
    # config.idp_entity_id_reader = "DeviseSamlAuthenticatable::DefaultIdpEntityIdReader"

    # You can set the name of a class that takes the response for a failed SAML request and the strategy,
    # and implements a #handle method. This method can then redirect the user, return error messages, etc.
    config.saml_failed_callback = "SamlFailedAuthCallback"

    # You can customize the named routes generated in case of named route collisions with
    # other Devise modules or libraries. Set the saml_route_helper_prefix to a string that will
    # be appended to the named route.
    # If saml_route_helper_prefix = 'saml' then the new_user_session route becomes new_saml_user_session
    # config.saml_route_helper_prefix = 'saml'

    # You can add allowance for clock drift between the sp and idp.
    # This is a time in seconds.
    # config.allowed_clock_drift_in_seconds = 0

    # In SAML responses, validate that the identity provider has included an InResponseTo
    # header that matches the ID of the SAML request. (Default is false)
    # config.saml_validate_in_response_to = false

    # We'd rather set the attribute map resolver to config/attribute-map.yml to adapt to clients' SAML responses
    # @see: https://github.com/apokalipto/devise_saml_authenticatable?tab=readme-ov-file#attribute-map-config-file
    # config.saml_attribute_map_resolver = "Saml::AttributeMapResolver"

    config.saml_route_helper_prefix = "saml"

    # Configure with your SAML settings (see ruby-saml's README for more information: https://github.com/onelogin/ruby-saml).
    config.saml_configure do |settings|
      settings.soft                               = Settings.idp.soft || false
      settings.assertion_consumer_service_url     = "https://#{Settings.host}/users/saml/auth"
      settings.assertion_consumer_service_binding = Settings.idp.assertion_consumer_service_binding
      settings.sp_entity_id                       = Settings.idp.sp_entity_id
      settings.idp_entity_id                      = Settings.idp.idp_entity_id
      settings.authn_context                      = Settings.idp.authn_context
      settings.idp_sso_service_url                = Settings.idp.sso_service_url
      settings.idp_slo_service_url                = Settings.idp.slo_service_url
      settings.idp_cert_fingerprint               = Settings.idp.cert_fingerprint
      settings.idp_cert_fingerprint_algorithm     = Settings.idp.cert_fingerprint_algorithm
      settings.name_identifier_format             = Settings.idp.name_identifier_format

      settings.security[:authn_requests_signed]             = false
      settings.security[:logout_requests_signed]            = false
      settings.security[:logout_responses_signed]           = false
      settings.security[:metadata_signed]                   = false
      settings.security[:digest_method]                     = XMLSecurity::Document::SHA256
      settings.security[:signature_method]                  = XMLSecurity::Document::RSA_SHA256
      settings.security[:embed_sign]                        = true
      settings.security[:double_quote_xml_attribute_values] = true
      settings.security[:want_assertions_signed]            = true
      settings.security[:want_assertions_encrypted]         = true
      settings.security[:want_name_id]                      = true
    end
  end
end
