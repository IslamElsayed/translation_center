require "spec_helper"

RSpec.describe TranslationCenter::ActivityQuery do
  let(:alice) { create(:user, email: "alice@example.com") }
  let(:bob) { create(:user, email: "bob@example.com") }
  let!(:billing) { create(:translation, translation_key: create(:translation_key, name: "billing.total"), lang: "en", translator: alice) }
  let!(:nav) { create(:translation, translation_key: create(:translation_key, name: "nav.home"), lang: "de", translator: bob) }

  def auditable_ids(query)
    query.activities.map(&:auditable_id).uniq
  end

  it "returns the audits of all translations by default" do
    expect(auditable_ids(described_class.new)).to contain_exactly(billing.id, nav.id)
  end

  it "filters by key name, language and translator" do
    expect(auditable_ids(described_class.new(translation_key_name: "bill"))).to eq([billing.id])
    expect(auditable_ids(described_class.new(lang: "de"))).to eq([nav.id])
    expect(auditable_ids(described_class.new(translator_identifier: "alice"))).to eq([billing.id])
  end

  it "filters by date" do
    billing.audits.update_all(created_at: 3.days.ago)

    expect(auditable_ids(described_class.new(created_at_gteq: 1.day.ago.to_date.to_s))).to eq([nav.id])
    expect(auditable_ids(described_class.new(created_at_lteq: 2.days.ago.to_date.to_s))).to eq([billing.id])
  end

  it "orders newest first" do
    billing.audits.update_all(created_at: 1.hour.ago)
    expect(described_class.new.activities.first.auditable_id).to eq(nav.id)
  end

  # auditable_id alone matched audits of any audited model with the same id
  it "ignores audits of other models" do
    Audited::Audit.create!(auditable_type: "User", auditable_id: billing.id, action: "update")
    expect(described_class.new.activities.map(&:auditable_type).uniq).to eq(["TranslationCenter::Translation"])
  end

  it "ignores blank and unknown attributes" do
    query = described_class.new("lang" => "", "translator_identifier" => nil, "instance_variable" => "x")
    expect(query.lang).to be_nil
    expect(query.instance_variables).not_to include(:@instance_variable)
  end
end
