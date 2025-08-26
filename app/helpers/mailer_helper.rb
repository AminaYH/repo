# frozen_string_literal: true

module MailerHelper
  def headerline title
    content_tag :h1,
                t(title),
                style: %(
      font-size: 24px;
      color: #fbcc03;
      margin-top: 0;
      margin-bottom: 20px;
    )
  end

  def paragraph title
    content_tag :p,
                t(title),
                style: %(
        margin-bottom: 15px;
    )
  end

  def call_to_action text, url
    content_tag :p,
                style: %(
        text-align: center
    ) do
      link_to t(text),
              url,
              style: %(
        display: inline-block;
        background-color: #fbcc03;
        color: #ffffff;
        padding: 12px 25px;
        border-radius: 5px;
        font-size: 16px;
        font-weight: bold;
        text-decoration: none;
      )
    end
  end

  def hello user
    content_tag :p,
                "#{t "devise.mailer.hello"} #{user.name},",
                style: %(
      margin-bottom: 15px;
  )
  end

  def opening opened
    content_tag :span,
                opened ? t("notifications_mailer.openings_notification.open") : t("notifications_mailer.openings_notification.closed"),
                style: %(
        background-color: #{opened ? "rgb(0,200,0)" : "rgb(255,100,100)"};
        padding: 3px;
        border-radius: 4px;
        font-weight: bold;
      )
  end
end
