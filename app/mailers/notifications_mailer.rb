class NotificationsMailer < ApplicationMailer
  # Subject can be set in your I18n file at config/locales/en.yml
  # with the following lookup:
  #
  #   en.notifications_mailer.openings_notification.subject
  #
  def openings_notification
    return unless params[:user] && params[:layer]

    @user = params[:user]
    @stations = params[:layer].features

    mail to: @user.email
  end

  def seed_complete
    return unless params[:user] && params[:organisation]

    @user = params[:user]
    @organisation = params[:organisation]
    @error = params[:error]

    mail to: @user.email
  end
end
