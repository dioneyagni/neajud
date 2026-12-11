require "rails_helper"

RSpec.describe "Pendências", type: :request do
  it "lists the pending pedidos and filters by área" do
    pedido = create(:pedido, tipo: "dtf")

    get pendencias_path
    expect(response.body).to include("Pedido ##{pedido.uuid.first(8)}", "Pedido sem cliente")

    get pendencias_path(area: "preco")
    expect(response.body).to include("Nada pendente")
  end

  it "lists the photos of a received montagem by montagem and filters by their área (2.14 3/3a)" do
    montagem = create(:arquivo, category: "complemento", extension: "cdr", extracao_estado: "extraida", filename: "colecao-verao")
    foto = create(:arquivo, category: "complemento", montagem: montagem, filename: "colecao-verao-foto-01")

    get pendencias_path(ver: "todas")
    expect(response.body).to include("colecao-verao", "data-foto=\"#{foto.uuid}\"", "Arquivo recebido (1)", "Todas (1)")

    get pendencias_path(area: "preco")
    expect(response.body).not_to include("data-foto=")
    get pendencias_path(area: "arquivo_recebido")
    expect(response.body).to include("data-foto=\"#{foto.uuid}\"")
  end

  it "dispenses a leftover photo and a montagem that does not extract, to the trash (2.14 3/3b3)" do
    montagem = create(:arquivo, category: "complemento", extension: "cdr", extracao_estado: "extraida")
    foto = create(:arquivo, category: "complemento", montagem: montagem)
    vazia = create(:arquivo, category: "complemento", extension: "cdr", extracao_estado: "sem_fotos", filename: "so-vetor")

    get pendencias_path(ver: "todas")
    expect(response.body).to include("Montagem que não extrai", "so-vetor", "Arquivo recebido (2)")
    post arquivo_dispensa_path(foto)
    post arquivo_dispensa_path(vazia)

    expect(response).to redirect_to(pendencias_path)
    expect([ foto.reload.deleted_at, vazia.reload.deleted_at ]).to all(be_present)
    get pendencias_path(ver: "todas")
    expect(response.body).not_to include("data-montagem-sem-fotos", "data-foto=")
  end

  it "refuses to dispense what is not a pendência (2.14 3/3b3)" do
    pronta = create(:arquivo, category: "complemento", extension: "cdr", extracao_estado: "extraida")

    post arquivo_dispensa_path(pronta)

    expect(response).to have_http_status(:not_found)
    expect(pronta.reload.deleted_at).to be_nil
  end

  it "resolves a photo into an approved arte and counts it out (2.14 3/3b)" do
    montagem = create(:arquivo, category: "complemento", extension: "cdr", extracao_estado: "extraida")
    foto = create(:arquivo, category: "complemento", montagem: montagem, filename: "colecao-foto-01")
    molde = create(:molde)

    get pendencias_path(ver: "todas")
    expect(response.body).to include("Resolver", arquivo_resolucao_path(foto))
    post arquivo_resolucao_path(foto), params: { molde_uuid: molde.uuid, numero: "20", nome: "Bluey Azul",
                                                original_file: fixture_file_upload("01.tif", "image/tiff") }

    expect(response).to redirect_to(pendencias_path)
    expect(foto.reload.foto_da_arte.titulo).to include("Bluey Azul")
    get pendencias_path(ver: "todas")
    expect(response.body).not_to include("data-foto=")
  end

  it "lists the artes of a molde and links the photo to the one chosen (2.14 3/3b)" do
    foto = create(:arquivo, category: "complemento", montagem: create(:arquivo, category: "complemento", extension: "cdr", extracao_estado: "extraida"))
    molde = create(:molde)
    arte = create(:arquivo, molde: molde)

    get artes_arquivo_resolucao_path(foto, format: :json), params: { molde_uuid: molde.uuid }
    expect(response.parsed_body["artes"].map { |a| a["arquivo_uuid"] }).to eq([ arte.uuid ])
    post arquivo_resolucao_path(foto), params: { arte_uuid: arte.uuid }

    expect(response).to redirect_to(pendencias_path)
    expect(foto.reload.foto_da_arte).to eq(arte.arte)
  end

  it "keeps the photo pending and says why when the form is incomplete (2.14 3/3b)" do
    montagem = create(:arquivo, category: "complemento", extension: "cdr", extracao_estado: "extraida")
    foto = create(:arquivo, category: "complemento", montagem: montagem)

    post arquivo_resolucao_path(foto), params: { numero: "20", nome: "X" }

    expect(response).to redirect_to(pendencias_path)
    expect(flash[:alert]).to include("Choose the molde")
    expect(foto.reload.foto_da_arte_id).to be_nil
  end

  it "says nothing is pending when so" do
    get pendencias_path
    expect(response.body).to include("Nada pendente")
  end
end

RSpec.describe "Responsáveis das pendências", type: :request do
  let(:atendimento) { create(:funcao, nome: "Atendimento", niveis: { "pedidos" => 1 }) }
  let(:ana) { create(:vinculo, funcao: atendimento).user }

  it "saves the função, then the person, and clears the person when the função changes" do
    patch responsavel_da_pendencia_path("preco"), params: { funcao_uuid: atendimento.uuid, user_uuid: ana.uuid }
    linha = ResponsavelDePendencia.find_by!(area: "preco")
    expect([ linha.funcao, linha.user ]).to eq([ atendimento, ana ])

    patch responsavel_da_pendencia_path("preco"), params: { funcao_uuid: create(:funcao).uuid, user_uuid: "" }
    expect(linha.reload.user).to be_nil

    patch responsavel_da_pendencia_path("preco"), params: { funcao_uuid: "" }
    expect(linha.reload.funcao).to be_nil
  end

  it "refuses a person of another função, saying why, and an unknown área" do
    patch responsavel_da_pendencia_path("preco"), params: { funcao_uuid: create(:funcao).uuid, user_uuid: ana.uuid }
    expect(flash[:alert]).to include("is not an active")
    expect(ResponsavelDePendencia.count).to eq(0)

    patch responsavel_da_pendencia_path("outra"), params: { funcao_uuid: atendimento.uuid }
    expect(response).to have_http_status(:not_found)
  end

  it "shows the block and the filters to who manages users, and Minhas lists theirs" do
    create(:pedido, tipo: "dtf")
    ResponsavelDePendencia.create!(area: "cliente", funcao: atendimento)
    get pendencias_path
    expect(response.body).to include("Responsáveis", "Sem responsável (0)")

    entrar_como(ana)
    get pendencias_path(ver: "minhas")
    expect(response.body).to include("Pedido sem cliente", "Você (Atendimento)")
    expect(response.body).not_to include("Responsáveis <span")
  end
end

RSpec.describe "Pendências por perfil (3/3)", type: :request do
  let(:atendimento) { create(:funcao, nome: "Atendimento", niveis: { "pedidos" => 1, "artes" => 1 }) }
  let(:ana) { create(:vinculo, funcao: atendimento).user }

  before do
    create(:pedido, tipo: "dtf")
    ResponsavelDePendencia.create!(area: "cliente", funcao: atendimento)
  end

  it "shows the count in the header and the strip on the home, only to who answers for something" do
    entrar_como(ana)
    get root_path
    expect(response.body).to include("pendencias-selo", "minhas-pendencias-faixa", "Abrir minhas pendências")

    ResponsavelDePendencia.find_by!(area: "cliente").update!(funcao: nil)
    get root_path
    expect(response.body).not_to include("pendencias-selo", "minhas-pendencias-faixa")
  end

  it "opens on Minhas when the person has some, and 'todas' lists everything" do
    entrar_como(ana)
    get pendencias_path
    expect(response.body).to include('aria-current="page"').and include("Minhas (")
    expect(response.body).to match(/aria-current="page"[^>]*data-ver="minhas"|data-ver="minhas"[^>]*aria-current="page"/)

    get pendencias_path(ver: "todas")
    expect(response.body).not_to match(/aria-current="page"[^>]*data-ver="minhas"|data-ver="minhas"[^>]*aria-current="page"/)
  end

  it "counts by área and pedido only what is the person's own" do
    ResponsavelDePendencia.create!(area: "preco", funcao: create(:funcao))
    resultado = PendenciasAbertas.call(Pedido.all, quem: QuemRespondePelaPendencia.new(ResponsavelDePendencia.all, ana))
    expect([ resultado.contagem(:cliente, :minhas), resultado.contagem(:preco, :minhas), resultado.pedidos_de(:minhas) ]).to eq([ 1, 0, 1 ])
    expect(resultado.filtrado_por(ver: :minhas).grupos.size).to eq(1)
  end
end
