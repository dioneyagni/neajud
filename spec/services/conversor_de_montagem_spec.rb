require "rails_helper"

RSpec.describe ConversorDeMontagem do
  let(:pasta) { Dir.mktmpdir("conversor-spec-") }
  let(:cdr) { Rails.root.join("spec/fixtures/files/montagem-vetorial.cdr") }
  after { FileUtils.rm_rf(pasta) }

  def script(corpo)
    caminho = File.join(pasta, "falso.sh")
    File.write(caminho, "#!/bin/sh\n#{corpo}\n")
    FileUtils.chmod(0o755, caminho)
    caminho
  end

  it "reports the pages the script converted" do
    conversor = described_class.new(comando: [ script(%(echo '{"paginas": 2}')) ])
    expect(conversor.call(cdr, File.join(pasta, "saida", "montagem.pdf"))).to eq(paginas: 2)
  end

  it "fails naming the file and the script's message when it exits non-zero" do
    conversor = described_class.new(comando: [ script("echo 'cdr2xhtml ausente' >&2; exit 3") ])
    expect { conversor.call(cdr, File.join(pasta, "m.pdf")) }.to raise_error(described_class::Falha, /exited 3 on .*montagem-vetorial.cdr.*: cdr2xhtml ausente/)
  end

  it "fails when the answer is not the expected JSON" do
    conversor = described_class.new(comando: [ script("echo 'oi'") ])
    expect { conversor.call(cdr, File.join(pasta, "m.pdf")) }.to raise_error(described_class::Falha, /expected JSON like/)
  end

  # The real script and libcdr on a minimal .cdr (one path in a Letter page of
  # 612x792): the PDF follows the CONTENT (106x120), not the page, so a drawing
  # that passes the page is never cut.
  it "converts a real .cdr to a PDF framed on its content" do
    destino = File.join(pasta, "montagem.pdf")
    expect(described_class.new.call(cdr, destino)).to eq(paginas: 1)
    expect(File.binread(destino, 5)).to eq("%PDF-")
    expect(`identify -density 72 #{Shellwords.escape(destino)} 2>/dev/null`).to match(/PDF 106x120/)
  end

  it "keeps a drawing that passes the page, over two pages, in one PDF" do
    anterior = ENV["PATH"]
    pagina = ->(x) { %(<svg:svg version="1.1" xmlns:svg="http://www.w3.org/2000/svg" width="8in" height="8in" viewBox="0 0 600 600"><svg:g><svg:path d="M#{x},10 L#{x + 900},10 L#{x + 900},300" style="stroke: #000000; fill: none;"/></svg:g></svg:svg>) }
    File.write(File.join(pasta, "cdr2xhtml"), "#!/bin/sh\ncat <<'SVG'\n#{pagina.call(0)}\n#{pagina.call(50)}\nSVG\n")
    FileUtils.chmod(0o755, File.join(pasta, "cdr2xhtml"))
    destino = File.join(pasta, "duas.pdf")
    ENV["PATH"] = "#{pasta}:#{anterior}"
    resultado = described_class.new.call(cdr, destino)
    expect(resultado).to eq(paginas: 2)
    expect(`identify -density 72 #{Shellwords.escape(destino)} 2>/dev/null`.lines.size).to eq(2)
    expect(`identify -density 72 #{Shellwords.escape(destino)}[0] 2>/dev/null`).to match(/PDF 681x/) # 908 px (900 of drawing + margins) of a 600 px page, in points
  ensure
    ENV["PATH"] = anterior if anterior
  end
end
