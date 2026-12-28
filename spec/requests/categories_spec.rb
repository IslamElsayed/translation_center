require "spec_helper"

RSpec.describe "Categories", type: :request do
  let(:category) { create(:category, name: "billing") }

  before { sign_in create(:admin) }

  def create_keys(count)
    Array.new(count) { |i| create(:translation_key, name: format("billing.key%02d", i)) }
  end

  it "lists the categories" do
    category
    get "/translation_center/categories"

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Billing")
  end

  it "lists the categories as json" do
    category
    get "/translation_center/categories.json"

    expect(response.parsed_body.map { |c| c["name"] }).to eq(["billing"])
  end

  describe "GET /categories/:id" do
    it "shows the first page of untranslated keys" do
      create_keys(2)

      get "/translation_center/categories/#{TranslationCenter::Category.find_by!(name: 'billing').id}"

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("billing.key00", "billing.key01")
    end

    it "remembers a valid filter in the session" do
      get "/translation_center/categories/#{category.id}", params: { filter: "translated" }
      expect(session[:current_filter]).to eq("translated")
    end

    # The filter used to be interpolated into a method name and sent.
    it "ignores an unknown filter" do
      get "/translation_center/categories/#{category.id}", params: { filter: "destroy" }

      expect(response).to have_http_status(:ok)
      expect(session[:current_filter]).to eq("untranslated")
      expect(TranslationCenter::Category.exists?(category.id)).to be(true)
    end

    it "renders the keys for js" do
      create_keys(1)
      get "/translation_center/categories/#{TranslationCenter::Category.find_by!(name: 'billing').id}.js", xhr: true

      expect(response.body).to include("billing.key00")
    end
  end

  describe "GET /categories/:id/more_keys" do
    # The offset was page - 1, so page 2 started at the second key and
    # repeated six keys from page 1.
    it "returns the next page without repeating keys" do
      keys = create_keys(TranslationCenter::TranslationKey::PER_PAGE + 2)
      billing = TranslationCenter::Category.find_by!(name: "billing")

      get "/translation_center/categories/#{billing.id}/more_keys.js", params: { page: 2 }, xhr: true

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(keys[7].name, keys[8].name)
      expect(response.body).not_to include(keys[6].name)
    end
  end

  it "deletes a category with its keys" do
    key = create(:translation_key, name: "billing.total")

    delete "/translation_center/categories/#{key.category.id}"

    expect(response).to redirect_to("http://www.example.com/translation_center/categories")
    expect(TranslationCenter::TranslationKey.exists?(key.id)).to be(false)
  end
end
