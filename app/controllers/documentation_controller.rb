# frozen_string_literal: true

class DocumentationController < ApplicationController
  before_action :set_breadcrumb
  before_action :set_documentation_page, only: %i[show]

  def index
    @documentation_pages = DocumentationPage.root_pages.with_roles current_user.roles
    authorize @documentation_pages, :page_list?, policy_class: DocumentationPagePolicy
  end

  def show
    render @documentation_page.view_path.gsub(".html.md", "")
  end

  private

  def set_breadcrumb
    breadcrumb "Documentation", "/documentation"
  end

  def set_documentation_page
    @documentation_page = DocumentationPage.find_by slug: params[:slug]
    Rails.logger.debug @documentation_page
    authorize @documentation_page
    breadcrumb @documentation_page.title, @documentation_page.slug
  end
end
