require "rails_helper"

RSpec.describe "Neajud.versao" do
  it "reads the VERSION file at the root" do
    esperada = Rails.root.join("VERSION").read.strip
    expect(Neajud.versao).to eq(esperada)
  end

  it "is a semantic version (MAJOR.MINOR.PATCH)" do
    expect(Neajud.versao).to match(/\A\d+\.\d+\.\d+\z/)
  end
end
