# frozen_string_literal: true

RSpec.shared_examples "a listing controller" do |model:|
  resource_singular = model.name.underscore.to_sym

  let(:organisation) { FactoryBot.create :organisation }
  let(:record) { FactoryBot.create resource_singular, organisation: }
  let(:records) { FactoryBot.create_list resource_singular, 5, organisation: }
  # Models that validate the presence of associated records require some
  # hacking in the factory to include associations in the attributes_for output.
  let(:valid_attributes) { FactoryBot.attributes_for resource_singular }
  # All factories must have a trait called :invalid
  let :invalid_attributes do
    FactoryBot.attributes_for resource_singular, :invalid
  end
  let(:update_attributes) { FactoryBot.attributes_for resource_singular, :updated }

  describe "GET /index" do
    before { records }

    it "requires login" do
      logout
      get index_url(format: ".json")
      expect(response).to have_http_status(:unauthorized)
        .or(have_http_status(:forbidden))
        .or(have_http_status(:method_not_allowed))
    end

    it "is accessible to superadmin" do
      sign_in create(:user, :superadmin)
      get index_url(format: ".json") + "?oid=#{organisation.id}"
      expect(response).to be_successful
      expect(JSON.parse(response.body).length).to be(5)
    end

    it "is accessible to any user of the organisation" do
      sign_in create(:user, organisation:)
      get index_url(format: ".json")
      expect(response).to be_successful
      expect(JSON.parse(response.body).length).to be(5)
    end

    it "is inaccessible to any user outside the organisation" do
      sign_in create(:user, organisation: create(:organisation))
      get index_url(format: ".json")
      expect(response).to be_successful
      expect(JSON.parse(response.body).length).to be(0)
    end
  end

  describe "GET #show" do
    before { record }

    it "requires login" do
      logout
      get show_url(record.id, format: ".json")
      expect(response).to have_http_status(:unauthorized)
        .or(have_http_status(:forbidden))
        .or(have_http_status(:method_not_allowed))
    end

    it "is accessible to superadmin" do
      sign_in create(:user, :superadmin)
      get show_url(record.id, format: ".json")
      expect(response).to be_successful
      expect(JSON.parse(response.body)["id"]).to eq(record.id)
    end

    it "is accessible to any user of the organisation" do
      sign_in create(:user, organisation:)
      get show_url(record.id, format: ".json")
      expect(response).to be_successful
      expect(JSON.parse(response.body)["id"]).to eq(record.id)
    end

    it "is inaccessible to any user outside the organisation" do
      sign_in create(:user, organisation: create(:organisation))
      get show_url(record.id, format: ".json")
      expect(response).to have_http_status(:unauthorized)
        .or(have_http_status(:forbidden))
        .or(have_http_status(:method_not_allowed))
    end
  end

  describe "POST #create", :features do
    before do
      unless valid_attributes[:location].nil?
        location = create(:layer_with_features, organisation:).features.first

        valid_attributes[:location_id] = location[:ogc_fid]
        valid_attributes[:location_type] = location.layer.feature_class_name
        valid_attributes.delete :location
      end
    end

    it "requires login" do
      logout
      post index_url(format: ".json"), params: {resource_singular => valid_attributes}
      expect(response).to have_http_status(:unauthorized)
        .or(have_http_status(:forbidden))
        .or(have_http_status(:method_not_allowed))
    end

    context "with valid attributes for superadmin" do
      it "saves the new #{resource_singular} in the database" do
        sign_in create(:user, :superadmin)
        expect do
          post index_url(format: ".json"),
               params: valid_attributes.to_json,
               headers: {"CONTENT_TYPE" => "application/json"}
        end.to change(model, :count).by(1)
      end

      it "returns created record" do
        sign_in create(:user, :superadmin)

        post index_url(format: ".json"),
             params: valid_attributes.to_json,
             headers: {"CONTENT_TYPE" => "application/json"}
        expect(response).to be_successful
        expect(JSON.parse(response.body)["id"]).not_to be(nil)
      end
    end

    context "with valid attributes for editor" do
      it "saves the new #{resource_singular} in the database" do
        sign_in create(:user, :editor, organisation:)
        expect do
          post index_url(format: ".json"),
               params: valid_attributes.to_json,
               headers: {"CONTENT_TYPE" => "application/json"}
        end
          .to change(model, :count).by(1)
      end

      it "returns created record" do
        sign_in create(:user, :editor, organisation:)
        post index_url(format: ".json"),
             params: valid_attributes.to_json,
             headers: {"CONTENT_TYPE" => "application/json"}
        expect(response).to be_successful
        expect(JSON.parse(response.body)["id"]).not_to be(nil)
      end
    end

    context "with valid attributes for regular user" do
      it "disallow" do
        sign_in create(:user, organisation:)
        post index_url(format: ".json"), params: {resource_singular => valid_attributes}
        expect(response).to have_http_status(:unauthorized)
          .or(have_http_status(:forbidden))
          .or(have_http_status(:method_not_allowed))
      end
    end

    context "with invalid attributes" do
      it "does not save the new #{resource_singular} in the database" do
        expect { post index_url(format: ".json"), params: {resource_singular => invalid_attributes} }
          .not_to change(model, :count)
      end

      it "does not return success" do
        post index_url(format: ".json"), params: {resource_singular => invalid_attributes}
        expect(response).not_to be_successful
      end
    end
  end

  describe "PATCH #update" do
    before do
      record
      update_attributes.delete :location
    end

    it "requires login" do
      logout
      patch show_url(record.id, format: ".json"), params: {resource_singular => valid_attributes}
      expect(response).to have_http_status(:unauthorized)
        .or(have_http_status(:forbidden))
        .or(have_http_status(:method_not_allowed))
    end

    context "with valid attributes for superadmin" do
      it "saves the new #{resource_singular} in the database" do
        sign_in create(:user, :superadmin)
        patch show_url(record.id, format: ".json"),
              params: update_attributes.to_json,
              headers: {"CONTENT_TYPE" => "application/json"}
        record.reload
        update_attributes.each_key { |key| expect(record[key]).to eq(update_attributes[key]) }
      end

      it "returns updated record" do
        sign_in create(:user, :superadmin)

        patch show_url(record.id, format: ".json"),
              params: update_attributes.to_json,
              headers: {"CONTENT_TYPE" => "application/json"}
        expect(response).to be_successful
        update_attributes.each_key do |key|
          expect(JSON.parse(response.body)[key.to_s.camelize(:lower)]).to eq(update_attributes[key])
        end
      end
    end

    context "with valid attributes for editor" do
      it "saves the new #{resource_singular} in the database" do
        sign_in create(:user, :editor, organisation:)
        patch show_url(record.id, format: ".json"),
              params: update_attributes.to_json,
              headers: {"CONTENT_TYPE" => "application/json"}
        record.reload
        update_attributes.each_key { |key| expect(record[key]).to eq(update_attributes[key]) }
      end

      it "returns updated record" do
        sign_in create(:user, :editor, organisation:)
        patch show_url(record.id, format: ".json"),
              params: update_attributes.to_json,
              headers: {"CONTENT_TYPE" => "application/json"}
        expect(response).to be_successful
        update_attributes.each_key do |key|
          expect(JSON.parse(response.body)[key.to_s.camelize(:lower)]).to eq(update_attributes[key])
        end
      end
    end

    context "with valid attributes for regular user" do
      it "disallow" do
        sign_in create(:user, organisation:)
        patch show_url(record.id, format: ".json"), params: {resource_singular => valid_attributes}
        expect(response).to have_http_status(:unauthorized)
          .or(have_http_status(:forbidden))
          .or(have_http_status(:method_not_allowed))
      end
    end

    context "with invalid attributes" do
      it "does not save the new #{resource_singular} in the database" do
        expect { patch show_url(record.id, format: ".json"), params: {resource_singular => invalid_attributes} }
          .not_to change(model, :count)
      end

      it "does not return success" do
        patch show_url(record.id, format: ".json"), params: {resource_singular => invalid_attributes}
        expect(response).not_to be_successful
      end
    end
  end

  describe "DELETE /destroy" do
    before { record }

    it "requires login" do
      logout
      delete show_url(record.id, format: ".json")
      expect(response).to have_http_status(:unauthorized)
        .or(have_http_status(:forbidden))
        .or(have_http_status(:method_not_allowed))
    end

    it "delete for superadmin" do
      sign_in create(:user, :superadmin)
      expect { delete show_url(record.id, format: ".json") }
        .to change(model, :count).by(-1)
      expect(response).to be_successful
    end

    it "delete for editor" do
      sign_in create(:user, :editor, organisation:)
      expect { delete show_url(record.id, format: ".json") }
        .to change(model, :count).by(-1)
      expect(response).to be_successful
    end

    it "fails for others" do
      sign_in create(:user, organisation:)
      expect { delete show_url(record.id, format: ".json") }
        .not_to change(model, :count)
      expect(response).not_to be_successful
    end
  end
end
