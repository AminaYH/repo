require "rails_helper"

RSpec.describe NotificationsMailer, type: :mailer do
  describe "openings_notification" do
    let(:map) { create :map }
    let(:user) { create :user, organisation: map.organisation, default_map: map }
    let(:layer) { create :swimwater_layer, organisation: user.organisation }
    let(:mail) { described_class.with(user:, layer:).openings_notification }

    it "renders the headers" do
      expect(mail.subject).to eq("Ouverture des sites de baignade")
      expect(mail.to).to eq([user.email])
      # expect(mail.from).to eq(["from@example.com"])
    end

    it "renders the body" do
      expect(mail.body.encoded.nil?).to be(false)
    end
  end
end
