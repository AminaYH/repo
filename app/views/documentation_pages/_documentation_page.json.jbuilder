# frozen_string_literal: true

json.extract! documentation_page, :id, :title, :position, :parent_page_id, :roles, :view_path, :created_at, :updated_at
json.url documentation_page_url(documentation_page, format: :json)
