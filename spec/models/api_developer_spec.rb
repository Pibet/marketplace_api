require "rails_helper"

RSpec.describe ApiDeveloper, type: :model do
  it "stores a BCrypt hash instead of the plaintext password" do
    developer = create_developer(password: "LabPassword123456!")

    expect(developer.password_digest).to start_with("$2")
    expect(developer.password_digest).not_to include("LabPassword123456!")
  end

  it "authenticates only with the correct password" do
    developer = create_developer(password: "LabPassword123456!")

    expect(developer.authenticate("LabPassword123456!")).to eq(developer)
    expect(developer.authenticate("wrong-password")).to be(false)
  end

  it "requires a password of at least 15 characters" do
    developer = described_class.new(name: "short_pw", password: "short")

    expect(developer).not_to be_valid
    expect(developer.errors[:password]).to be_present
  end

  it "strips whitespace from the name" do
    expect(create_developer(name: "  spaced  ").name).to eq("spaced")
  end

  it "rejects duplicate names (model validation)" do
    create_developer(name: "dup_dev")
    duplicate = described_class.new(name: "dup_dev", password: "LabPassword123456!")

    expect(duplicate).not_to be_valid
  end

  it "rejects duplicate names at the database level (unique index)" do
    create_developer(name: "dup_db")
    duplicate = described_class.new(name: "dup_db", password: "LabPassword123456!")

    expect do
      described_class.transaction(requires_new: true) { duplicate.save!(validate: false) }
    end.to raise_error(ActiveRecord::RecordNotUnique)
  end
end
