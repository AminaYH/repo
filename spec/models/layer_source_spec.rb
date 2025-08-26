# frozen_string_literal: true

# == Schema Information
#
# Table name: layer_sources
#
#  id                :bigint           not null, primary key
#  fields            :json
#  is_child_default  :boolean          default(FALSE)
#  is_import_default :boolean          default(FALSE)
#  name              :string
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#
require "rails_helper"

RSpec.describe LayerSource, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
