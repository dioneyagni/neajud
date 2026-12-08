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
    expect(conversor.call(cdr, File.join(pasta, "saida", "montagem.pdf"))).to eq(paginas: 2, aviso: nil)
  end

  it "reports the caveat the script gives" do
    conversor = described_class.new(comando: [ script(%(echo '{"paginas": 1, "aviso": "sem recorte"}')) ])
    expect(conversor.call(cdr, File.join(pasta, "m.pdf"))).to eq(paginas: 1, aviso: "sem recorte")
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
    expect(described_class.new.call(cdr, destino)).to eq(paginas: 1, aviso: nil)
    expect(File.binread(destino, 5)).to eq("%PDF-")
    expect(`identify -density 72 #{Shellwords.escape(destino)} 2>/dev/null`).to match(/PDF 106x120/)
  end

  it "keeps a drawing that passes the page, over two pages, in one PDF" do
    anterior = ENV.to_h.slice("PATH", "NEAJUD_LIBCDR_BIN")
    pagina = ->(x) { %(<svg:svg version="1.1" xmlns:svg="http://www.w3.org/2000/svg" width="8in" height="8in" viewBox="0 0 600 600"><svg:g><svg:path d="M#{x},10 L#{x + 900},10 L#{x + 900},300" style="stroke: #000000; fill: none;"/></svg:g></svg:svg>) }
    File.write(File.join(pasta, "cdr2xhtml"), "#!/bin/sh\ncat <<'SVG'\n#{pagina.call(0)}\n#{pagina.call(50)}\nSVG\n")
    FileUtils.chmod(0o755, File.join(pasta, "cdr2xhtml"))
    destino = File.join(pasta, "duas.pdf")
    ENV["PATH"] = "#{pasta}:#{anterior['PATH']}"
    ENV["NEAJUD_LIBCDR_BIN"] = File.join(pasta, "sem-ferramenta")
    resultado = described_class.new.call(cdr, destino)
    expect(resultado).to eq(paginas: 2, aviso: nil)
    expect(`identify -density 72 #{Shellwords.escape(destino)} 2>/dev/null`.lines.size).to eq(2)
    expect(`identify -density 72 #{Shellwords.escape(destino)}[0] 2>/dev/null`).to match(/PDF 681x/) # 908 px (900 of drawing + margins) of a 600 px page, in points
  ensure
    anterior&.each { |chave, valor| ENV[chave] = valor }
    ENV.delete("NEAJUD_LIBCDR_BIN") unless anterior&.key?("NEAJUD_LIBCDR_BIN")
  end

  # CorelDRAW 18+: the artwork of a PowerClip is a first, extra page (libcdr with the
  # project's patch); the container is the biggest outline of the page it falls on.
  describe "a montagem with its art in a clpt list" do
    let(:com_clpt) { Rails.root.join("spec/fixtures/files/montagem-com-clpt.cdr") }
    let(:destino) { File.join(pasta, "clip.pdf") }

    def svg(corpo)
      %(<svg:svg version="1.1" xmlns:svg="http://www.w3.org/2000/svg" width="8in" height="8in" viewBox="0 0 600 600"><svg:g id="Layer1000">#{corpo}</svg:g></svg:svg>)
    end

    def traco(x0, y0, x1, y1, cor)
      %(<svg:path d="M#{x0},#{y0}\nL#{x1},#{y0}\nL#{x1},#{y1}\nL#{x0},#{y1}\nZ" style="stroke: none; fill: #{cor}; "/>)
    end

    def converter_com(ferramenta, svg_da_ferramenta)
      bin = File.join(pasta, "bin")
      FileUtils.mkdir_p(bin)
      File.write(File.join(bin, ferramenta), "#!/bin/sh\ncat <<'SVG'\n#{svg_da_ferramenta}\nSVG\n")
      FileUtils.chmod(0o755, File.join(bin, ferramenta))
      anterior = ENV.to_h.slice("PATH", "NEAJUD_LIBCDR_BIN")
      ENV["NEAJUD_LIBCDR_BIN"] = ferramenta == "cdr2xhtml-neajud" ? bin : File.join(pasta, "vazio")
      ENV["PATH"] = "#{bin}:#{anterior['PATH']}" if ferramenta == "cdr2xhtml"
      described_class.new.call(com_clpt, destino)
    ensure
      ENV["PATH"] = anterior["PATH"]
      anterior.key?("NEAJUD_LIBCDR_BIN") ? ENV["NEAJUD_LIBCDR_BIN"] = anterior["NEAJUD_LIBCDR_BIN"] : ENV.delete("NEAJUD_LIBCDR_BIN")
    end

    let(:contorno_e_furo) { traco(50, 50, 450, 450, "#3a3a3a") + traco(440, 440, 446, 446, "#ffffff") }

    it "clips the art by the biggest outline and frames the page on the outline" do
      arte = svg(traco(100, 100, 500, 500, "#ff0000"))
      resultado = converter_com("cdr2xhtml-neajud", arte + svg(contorno_e_furo))
      expect(resultado).to eq(paginas: 1, aviso: nil)
      # outline 400 px + 4 px of margin each side = 408 px = 306 pt; the art (to 500) did not widen it
      expect(`identify -density 72 #{Shellwords.escape(destino)} 2>/dev/null`).to match(/PDF 306x306/)
      png = File.join(pasta, "clip.png")
      system("gs", "-q", "-sDEVICE=png16m", "-r72", "-o", png, destino, exception: true)
      expect(`convert #{Shellwords.escape(png)} -format '%[pixel:p{150,150}]' info:`).to match(/red|#FF0000|srgb\(255,0,0\)/i)
    end

    it "puts the art on a page of its own, with a warning, when it falls on no outline" do
      arte = svg(traco(2000, 2000, 2200, 2200, "#ff0000"))
      resultado = converter_com("cdr2xhtml-neajud", arte + svg(contorno_e_furo))
      expect(resultado[:paginas]).to eq(2)
      expect(resultado[:aviso]).to include("página à parte")
    end

    it "warns that only the outline comes out when the project's libcdr is not installed" do
      resultado = converter_com("cdr2xhtml", svg(contorno_e_furo))
      expect(resultado[:aviso]).to include("só traz o contorno", "bin/instalar-libcdr")
    end
  end
end
