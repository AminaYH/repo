# frozen_string_literal: true

# == Schema Information
#
# Table name: documentation_pages
#
#  id                                             :bigint           not null, primary key
#  position(Page position in the documentation)   :integer          default(0), not null
#  roles(List of roles that can access this page) :jsonb            not null, is an Array
#  title(Page title)                              :string(255)      default("Sans titre"), not null
#  view_path(Path to the view file)               :string           not null
#  created_at                                     :datetime         not null
#  updated_at                                     :datetime         not null
#  parent_page_id(Parent page)                    :bigint
#
# Indexes
#
#  index_documentation_pages_on_parent_page_id  (parent_page_id)
#
# Foreign Keys
#
#  fk_rails_...  (parent_page_id => documentation_pages.id)
#
require "rails_helper"

RSpec.describe DocumentationPage, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
