require "rails_helper"

RSpec.describe AmostrasDoExemplo do
  it "hands back a TIFF copy at the asked side, 300 dpi, cycling through the images" do
    amostras = described_class.new
    medidas = [ 0, 1 ].map { |indice| amostras.amostra(indice, 25.4) { |upload| `identify -format '%w %x' #{upload.tempfile.path}`.strip } }
    expect(medidas).to eq([ "300 300", "300 300" ])
  end

  it "refuses a folder without any .tif, naming it" do
    Dir.mktmpdir do |pasta|
      expect { described_class.new(pasta: Pathname.new(pasta)) }.to raise_error(ArgumentError, /no sample image in #{Regexp.escape(pasta)}/)
    end
  end

  it "reports the command's output when the scaling fails" do
    falho = instance_double(ComandoExterno, rodar: ComandoExterno::Resultado.new("boom", false))
    expect { described_class.new(comando: falho).amostra(0, 10) { nil } }.to raise_error(/could not scale .*boom/)
  end
end
