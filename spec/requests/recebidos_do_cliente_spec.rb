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

  # Regression: a .cdr sent through the gallery with a kind of work chosen
  # (calçado, etiqueta…) was given an arte of that kind, as if it were one.
  it "a montagem sent through the gallery is a complemento with no arte, whatever kind is chosen" do
    post arquivos_path, params: { arquivo: { tipo: "calcado", original_file: Rack::Test::UploadedFile.new(Rails.root.join("spec/fixtures/files/montagem.cdr"), "application/octet-stream") } },
                        headers: { "Accept" => "application/json" }
    expect(response).to have_http_status(:created)
    expect(response.parsed_body["arte_uuid"]).to be_nil
    montagem = Arquivo.find_by!(uuid: response.parsed_body["uuid"])
    expect([ montagem.category, montagem.arte_id ]).to eq([ "complemento", nil ])
  end

  # Safety net for a lost broadcast: the page polls this until the extraction ends.
  it "reports the processamento as not final while the montagem is still being extracted, and final after" do
    montagem = create(:arquivo, extension: "cdr", category: "complemento", extracao_estado: nil)
    create(:arquivo_version, arquivo: montagem, status: :processed)
    get processamento_arquivo_path(montagem, format: :json)
    expect(response.parsed_body["final"]).to be(false)
    montagem.update!(extracao_estado: "extraida")
    get processamento_arquivo_path(montagem, format: :json)
    expect(response.parsed_body["final"]).to be(true)
  end
end
