# Preview all emails at http://localhost:3000/rails/mailers/notifications_mailer
class NotificationsMailerPreview < ActionMailer::Preview

  # Preview this email at http://localhost:3000/rails/mailers/notifications_mailer/openings_notification
  def openings_notification
    NotificationsMailer.openings_notification
  end

  def seed_complete
    NotificationsMailer.with(user: User.first, organisation: Organisation.first).seed_complete
  end


end
