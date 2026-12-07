require "rails_helper"

# Etapa 2.14 (1/3): the montagem a cliente sent, kept as complemento.
RSpec.describe "Recebidos do cliente", type: :request do
  let(:client) { create(:client) }
  let(:pdf) { Rails.root.join("tmp/recebidos-spec-montagem.ai").to_s }

  before { system("convert", "-size", "10x10", "xc:red", "PDF:#{pdf}", exception: true) }
  after { FileUtils.rm_f(pdf) }

  def enviar(arquivo, nome: "montagem.ai")
    post recebidos_client_path(client), params: { arquivo: { original_file: Rack::Test::UploadedFile.new(arquivo, "application/pdf", original_filename: nome) } }
  end

  it "keeps a .ai as the client's complemento, listed on his page and out of the gallery count" do
    expect { enviar(pdf) }.to change { Arquivo.where(category: "complemento", client: client).count }.by(1)
    expect(response).to redirect_to(client_path(client, anchor: "arquivos-recebidos"))
    get client_path(client)
    expect(response.body).to include("Arquivos recebidos", "montagem")
  end

  it "refuses a file that is not a montagem, saying the expected types" do
    expect { enviar(pdf, nome: "arte.tif") }.not_to change(Arquivo, :count)
    expect(flash[:alert]).to include("arte.tif", ".cdr or .ai")
  end

  it "asks for a file when none is sent" do
    post recebidos_client_path(client)
    expect(flash[:alert]).to include("Choose a file")
  end

  it "needs artes: editar" do
    entrar_com_funcao(niveis: { "artes" => 1 })
    expect { enviar(pdf) }.not_to change(Arquivo, :count)
    expect(response).to have_http_status(:forbidden)
  end
end
