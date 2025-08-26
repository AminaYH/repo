module RequestHelpers
  def expect_not_authorized
    expect(response).to have_http_status :found
    expect(flash[:alert]).to be_present
  end

  def require_login_web
    expect_not_authorized
    expect(response).to redirect_to(new_user_session_path)
  end

  def index_url format: ""
    url = Rails.application.routes.url_helpers.public_send "#{resource_name}_url"
    url = url.gsub("/assets", "/api/assets") if resource_name == "assets"
    url + format
  end

  def show_url resource_id, format: ""
    url = Rails.application.routes.url_helpers.public_send "#{resource_name.singularize}_url", resource_id
    url = url.gsub("/assets/", "/api/assets/") if resource_name == "assets"
    url + format
  end

  def new_url
    Rails.application.routes.url_helpers.public_send "new_#{resource_name.singularize}_url"
  end

  def edit_url resource_id
    Rails.application.routes.url_helpers.public_send "edit_#{resource_name.singularize}_url", resource_id
  end

  def resource_url resource_id = nil
    if resource_id
      show_url resource_id
    else
      index_url
    end
  end

  private

  def resource_name
    subject.name.gsub("Controller", "").demodulize.underscore.pluralize
  end
end
