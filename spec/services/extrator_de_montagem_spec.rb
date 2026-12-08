require "rails_helper"

RSpec.describe ExtratorDeMontagem do
  let(:pasta) { Dir.mktmpdir("extrator-spec-") }
  after { FileUtils.rm_rf(pasta) }

  def script(corpo)
    caminho = File.join(pasta, "falso.sh")
    File.write(caminho, "#!/bin/sh\n#{corpo}\n")
    FileUtils.chmod(0o755, caminho)
    caminho
  end

  it "lists the photos the script reports, with their full paths" do
    extrator = described_class.new(comando: [ script(%(echo '[{"arquivo":"foto_00.tif","largura":8,"altura":4}]')) ])
    expect(extrator.call("/x/montagem.cdr", pasta)).to eq([ { arquivo: File.join(pasta, "foto_00.tif"), largura: 8, altura: 4 } ])
  end

  it "fails naming the file and the script's message when it exits non-zero" do
    extrator = described_class.new(comando: [ script("echo 'sem Bitmaps.dat' >&2; exit 2") ])
    expect { extrator.call("/x/montagem.cdr", pasta) }.to raise_error(described_class::Falha, %r{exited 2 on "/x/montagem.cdr": sem Bitmaps.dat})
  end

  it "fails when the answer is not the expected list" do
    extrator = described_class.new(comando: [ script("echo 'oi'") ])
    expect { extrator.call("/x/montagem.cdr", pasta) }.to raise_error(described_class::Falha, /expected a JSON list/)
  end

  # The real script, on a minimal .cdr (X4+ zip, one 160x160 24-bit bitmap).
  it "extracts the photo of a real .cdr as a TIFF" do
    fotos = described_class.new.call(Rails.root.join("spec/fixtures/files/montagem.cdr"), pasta)
    expect(fotos.map { |f| f.values_at(:largura, :altura) }).to eq([ [ 160, 160 ] ])
    expect(File.exist?(fotos.first[:arquivo])).to be(true)
  end

  it "fails on a .cdr that is not a zip" do
    falso = File.join(pasta, "ruim.cdr")
    File.write(falso, "nao sou zip")
    expect { described_class.new.call(falso, pasta) }.to raise_error(described_class::Falha, /exited 2/)
  end
end
