# frozen_string_literal: true

require "saml"
class Saml
  class AttributeMapResolver < DeviseSamlAuthenticatable::DefaultAttributeMapResolver
    def attribute_map
      issuer = saml_response.issuers.first
      case issuer
        when /.auth0.com$/
          {
            "http://schemas.xmlsoap.org/ws/2005/05/identity/claims/emailaddress" => "email",
            "http://schemas.xmlsoap.org/ws/2005/05/identity/claims/givenname" => "first_name",
            "http://schemas.xmlsoap.org/ws/2005/05/identity/claims/surname" => "last_name",
            "http://schemas.xmlsoap.org/ws/2005/05/identity/claims/upn" => "username"
          }
      end
    end
  end
end
