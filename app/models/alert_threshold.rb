# == Schema Information
#
# Table name: alert_thresholds
#
#  id         :integer          not null, primary key
#  name       :string
#  color      :string
#  created_at :datetime         not null
#  updated_at :datetime         not null
#

class AlertThreshold < ApplicationRecord
  def label
    "Vigilance #{name}"
  end
end
