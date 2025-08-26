# == Schema Information
#
# Table name: localisations
#
#  id               :bigint           not null, primary key
#  latitude         :float            not null
#  localisable_type :string           not null
#  longitude        :float            not null
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#  localisable_id   :bigint           not null
#
# Indexes
#
#  index_localisations_on_localisable  (localisable_type,localisable_id)
#
require 'rails_helper'

RSpec.describe Localisation, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
