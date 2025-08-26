# frozen_string_literal: true

module UsersHelper
  def user_link user
    if user.is_a? User
      link_to user.username, user
    elsif user.is_a?(Hash) && user.symbolize_keys[:name]
      user.symbolize_keys[:name]
    else
      user.to_s
    end
  end

  def me?
    current_user == @user
  end

  def quotas organisation
    organisation.user_roles.group(:name, :precedence).count.each_with_index.map { |o, index| [o[0][0], o[1], index] }
  end
end
