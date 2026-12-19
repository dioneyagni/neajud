require "rails_helper"

RSpec.describe MiniaturaDaPrevia do
  let(:pasta) { Dir.mktmpdir("miniatura") }
  let(:png) { File.join(pasta, "preview.png") }

  after { FileUtils.rm_rf(pasta) }

  def grande
    system("convert", "-size", "1200x800", "xc:red", png) || raise("convert failed")
  end

  describe ".gerar" do
    it "writes a WebP of at most 400 px beside the preview" do
      grande
      caminho = described_class.gerar(png)
      dimensoes = `identify -format "%wx%h %m" #{caminho}[0]`.strip
      expect([ caminho, dimensoes ]).to eq([ File.join(pasta, "miniatura.webp"), "400x267 WEBP" ])
    end

    it "does not enlarge a preview smaller than the side" do
      system("convert", "-size", "100x80", "xc:red", png)
      expect(`identify -format "%wx%h" #{described_class.gerar(png)}[0]`).to eq("100x80")
    end

    it "makes none for an SVG preview" do
      svg = File.join(pasta, "preview.svg")
      File.write(svg, "<svg/>")
      expect(described_class.gerar(svg)).to be_nil
    end

    it "logs the preview and returns nil when the picture can't be read" do
      File.write(png, "not a png")
      expect(Rails.logger).to receive(:error).with(/convert failed for #{Regexp.escape(png)}/)
      expect(described_class.gerar(png)).to be_nil
    end
  end

  describe ".existente" do
    it "is nil until the thumbnail exists, then its path" do
      grande
      antes = described_class.existente(png)
      described_class.gerar(png)
      expect([ antes, described_class.existente(png) ]).to eq([ nil, File.join(pasta, "miniatura.webp") ])
    end

    it "is nil without a preview" do
      expect(described_class.existente(nil)).to be_nil
    end
  end
end
