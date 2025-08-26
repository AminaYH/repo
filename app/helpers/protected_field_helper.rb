module ProtectedFieldHelper
  def user_can_see_encrypted_field? user, object
    Rails.logger.info "Editor #{user.editor?} Role #{user.role}, object has organisation #{object.respond_to? :organisation}, userorg: #{user.organisation.id}, objectorg: #{object.organisation.id}, same #{object.organisation == user.organisation}"
    user.editor? && (!object.respond_to?(:organisation) || object.organisation == user.organisation)
  end

  def access_restricted object, field, user
    v = object.send field
    v if v.blank?
    return "******" unless user_can_see_encrypted_field? user, object

    v
  end
end
