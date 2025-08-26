# frozen_string_literal: true

%w[admin user].each { |role| Role.find_or_create_by name: role }

[
  {
    "title" => "Utilisateurs",
    "roles" => %w[admin user],
    "view_path" => "documentation/user/index.html.md",
    "slug" => "utilisateurs"
  },
  {
    "title" => "Administrateurs",
    "parent_page_id" => nil,
    "roles" => ["admin"],
    "slug" => "administrateurs",
    "view_path" => "documentation/admin/index.html.md"
  },
  {
    "title" => "API",
    "roles" => %w[admin user],
    "slug" => "api",
    "view_path" => "documentation/api/index.html.md"
  }
].each do |page|
  doc_page = DocumentationPage.find_or_initialize_by slug: page["slug"]
  doc_page.update! page
end

user_doc_page = DocumentationPage.find_by slug: "utilisateurs"
admin_doc_page = DocumentationPage.find_by slug: "administrateurs"
# api_doc_page = DocumentationPage.find_by(slug: 'api')

[
  {
    "title" => "Gérer son compte",
    "parent_page_id" => user_doc_page.id,
    "roles" => %w[admin user],
    "view_path" => "documentation/user/manage_account.html.md"
  },
  {
    "title" => "Editer son compte",
    "parent_page_id" => user_doc_page.id,
    "roles" => %w[admin user],
    "view_path" => "documentation/user/update_account.html.md"
  },
  {
    "title" => "Gérer la carte",
    "parent_page_id" => user_doc_page.id,
    "roles" => %w[admin user],
    "view_path" => "documentation/user/manage_map.html.md"
  },
  {
    "title" => "Gérer les prévisions",
    "parent_page_id" => admin_doc_page.id,
    "roles" => ["admin"],
    "view_path" => "documentation/admin/manage_forecasts.html.md"
  },
  {
    "title" => "Gérer les utilisateurs",
    "parent_page_id" => admin_doc_page.id,
    "roles" => ["admin"],
    "view_path" => "documentation/admin/manage_users.html.md"
  },
  {
    "title" => "Gérer les couches de données",
    "parent_page_id" => admin_doc_page.id,
    "roles" => ["admin"],
    "view_path" => "documentation/admin/manage_layers.html.md"
  }
].each do |page|
  doc_page = DocumentationPage.find_or_initialize_by slug: page["slug"]
  doc_page.update page
end
