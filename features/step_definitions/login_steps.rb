# frozen_string_literal: true

Soit(/^j'ai le rôle "([^"]*)"$/) do |role|
  email = "moi@example.com"
  pass = "gjpigjrpag98u8493tl"

  user = User.create! email: email, password: pass, password_confirmation: pass
  user.add_role role

  visit new_user_session_path
  within "form" do
    fill_in "user_email", with: email
    fill_in "user_password", with: pass
    check "accept_tos"
  end

  click_button "authenticate"
end
