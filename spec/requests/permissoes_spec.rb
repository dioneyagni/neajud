require "rails_helper"
require_relative "../support/construcoes"

# Etapa 0.5 (2/4): every route refuses (403) a função below its requirement
# and lets through one that has exactly it. One row per requirement, not per
# route: the controllers declare them (ControleDeAcesso).
RSpec.describe "Permissões por função", type: :request, sem_login: true do
  let(:arte) { create(:arquivo, category: "artes") }
  let(:corte) { create(:arquivo, :corte) }
  let(:client) { create(:client) }
  let(:modelo) { create(:modelo) }
  let(:peca) { create(:peca) }
  let(:molde) { create(:molde) }
  let(:pedido) { create(:pedido) }
  let(:tamanho) { create(:tamanho, arquivo: corte) }
  let(:construcao) { montar_construcao([ material_de_dublagem("Oxford"), "trama" ], [ material_de_dublagem("Lona"), material_de_dublagem("Filme", tipo: "filme", micras: 35) ]).tap(&:save!) }

  # [description, area, level needed, request]
  REQUISITOS = [
    [ "list pedidos", "pedidos", 1, -> { get pedidos_path } ],
    [ "open a pedido", "pedidos", 1, -> { get resumo_pedido_path(pedido) } ],
    [ "open a pedido's Corte page", "pedidos", 1, -> { get corte_pedido_path(pedido) } ],
    [ "open a pedido's Impressão page", "pedidos", 1, -> { get impressao_pedido_path(pedido) } ],
    [ "open a pedido's Estamparia page", "pedidos", 1, -> { get etapa_pedido_path(pedido, etapa: "estamparia") } ],
    [ "set a file's side", "artes", 2, -> { patch definir_lado_arquivo_arte_path(arte), params: { lado: "direito" } } ],
    [ "see a size's drawing", "pedidos", 1, -> { get preview_tamanho_path(tamanho) } ],
    [ "set a molde part's pieces per pair", "catalogo", 2, -> { patch update_peca_config_molde_path(molde, molde_peca_uuid: molde.molde_pecas.create!(peca: create(:peca)).uuid), params: { pecas_por_par: "2" } } ],
    [ "create a pedido", "pedidos", 2, -> { post pedidos_path } ],
    [ "list artes to add to a pedido", "pedidos", 2, -> { get artes_para_adicionar_pedidos_path(molde_uuid: molde.uuid), as: :json } ],
    [ "trash a pedido", "pedidos", 3, -> { delete pedido_path(pedido) } ],
    # Etapa 2.6b1: a DTF draft's delivery, extra rows and client.
    [ "set a DTF pedido's delivery", "pedidos", 2, -> { patch dtf_pedido_path(create(:pedido, tipo: "dtf")), params: { entrega: "cortada" } } ],
    [ "set a DTF line's extra rows", "pedidos", 2, -> { patch dtf_fileiras_pedido_path(create(:pedido, tipo: "dtf")), params: { fileiras_extras: "1" } } ],
    # Etapa 2.7a: a tecido draft's client and its items.
    [ "set a tecido pedido's client", "pedidos", 2, -> { patch tecido_pedido_path(create(:pedido, tipo: "tecido")), params: { client_uuid: create(:client).uuid } } ],
    # Etapa 2.3d1: any draft's fabric owner and paper / film.
    [ "set whose fabric a pedido is on", "pedidos", 2, -> { patch materiais_pedido_path(create(:pedido)), params: { dono_tecido: "empresa" } } ],
    [ "set a tecido item's meters", "pedidos", 2, -> { patch tecido_item_pedido_path(create(:pedido, tipo: "tecido")), params: { metros: "1" } } ],
    # 20/10/2026: the tecido pedidos' list and repeating one.
    [ "list the tecido pedidos", "pedidos", 1, -> { get pedidos_tecido_path } ],
    # Painel 1/4: the Painel, a row and its items; the delivery date.
    [ "open the Painel", "pedidos", 1, -> { get painel_path } ],
    [ "list the pendências", "pedidos", 1, -> { get pendencias_path } ],
    [ "get a Painel row's items", "pedidos", 1, -> { get itens_do_painel_path(pedido.uuid) } ],
    [ "set a pedido's delivery date", "pedidos", 2, -> { patch prazo_pedido_path(pedido), params: { prazo_entrega: "2026-11-20" } } ],
    [ "open a tecido pedido's repeat screen", "pedidos", 2, -> { get repetir_pedido_path(create(:pedido, tipo: "tecido", status: "entregue")) } ],
    [ "repeat a tecido pedido", "pedidos", 2, -> { post repetir_pedido_path(create(:pedido, tipo: "tecido", status: "entregue")) } ],
    [ "list clients", "clientes", 1, -> { get clients_path } ],
    [ "register a client", "clientes", 2, -> { post clients_path, params: { client: { name: "Novo", responsible: "X" } } } ],
    [ "trash a client", "clientes", 3, -> { delete client_path(client) } ],
    [ "open an arte", "artes", 1, -> { get arquivo_path(arte) } ],
    [ "edit an arte's time", "artes", 2, -> { patch update_time_arquivo_path(arte), params: { annotated_seconds: 60 } } ],
    [ "set an arte's referência and name", "artes", 2, -> { patch arquivo_nome_arte_path(arte), params: { nome: "X" } } ],
    [ "join a repeated arte as a new version", "artes", 2, -> { post tornar_versao_arquivo_nome_arte_path(arte), params: { original_uuid: arte.uuid } } ],
    [ "take a file out of its arte", "artes", 2, -> { post separar_arquivo_arte_path(arte) } ],
    [ "bring other artes into an arte", "artes", 2, -> { post trazer_arquivo_arte_path(arte), params: { origem_uuids: [ arte.uuid ] } } ],
    [ "add a file to an arte", "artes", 2, -> { post acrescentar_arquivo_arte_path(arte) } ],
    [ "make a file its part's piloto", "artes", 2, -> { post tornar_piloto_arquivo_arte_path(arte) } ],
    [ "create the empty arte of an upload group", "artes", 2, -> { post artes_path, as: :json } ],
    [ "send a piloto back to production", "artes", 2, -> { post voltar_para_producao_arquivo_arte_path(arte) } ],
    [ "trash an arte", "artes", 3, -> { delete arquivo_path(arte) } ],
    [ "open a corte (Catálogo)", "catalogo", 1, -> { get arquivo_path(corte) } ],
    [ "change a corte's cut type (Catálogo)", "catalogo", 2, -> { patch update_tipo_corte_arquivo_path(corte), params: { tipo_corte: "apenas_corte" } } ],
    [ "change how a corte's pieces may turn (Catálogo)", "catalogo", 2, -> { patch update_giro_arquivo_path(corte), params: { giro: "90" } } ],
    [ "detect a corte's sizes again (Catálogo)", "catalogo", 2, -> { post redetectar_tamanhos_arquivo_path(corte) } ],
    [ "trash a corte (Catálogo)", "catalogo", 3, -> { delete arquivo_path(corte) } ],
    [ "list modelos", "catalogo", 1, -> { get modelos_path } ],
    [ "register a peça", "catalogo", 2, -> { post pecas_path, params: { peca: { nome: "Nova" } } } ],
    [ "trash a molde", "catalogo", 3, -> { delete molde_path(molde) } ],
    [ "add a part to a molde", "catalogo", 2, -> { post adicionar_parte_molde_path(molde), params: { peca_uuid: peca.uuid } } ],
    [ "remove a molde's part", "catalogo", 2, -> { delete remover_parte_molde_path(molde, molde_peca_uuid: molde.molde_pecas.create!(peca: create(:peca)).uuid) } ],
    [ "list materials", "estoque", 1, -> { get materiais_path } ],
    [ "open the new movement form", "estoque", 2, -> { get new_movimento_path } ],
    [ "set a material's type and price", "estoque", 2, -> { patch material_path(MateriaPrima.create!(grupo_material: GrupoMaterial.find_or_create_by!(nome: "Oxford"), cor_material: CorMaterial.find_or_create_by!(nome: "Azul"), largura: "1.40", gramatura: "1g")), params: { materia_prima: { preco_metro: "1" } } } ],
    # Dublagem 1/5: the groups as families.
    [ "list the material groups", "estoque", 1, -> { get grupo_materiais_path } ],
    # Dublagem 2/5: the network, read only.
    [ "see the dublagem network", "estoque", 1, -> { get rede_de_dublagens_path } ],
    # Rede editável 2/2a: a ligação's page, read only without the action.
    [ "open a ligação of the network", "estoque", 1, -> { importar_rede_de_dublagens && get(rede_ligacao_path(LigacaoDublagem.first)) } ],
    # Dublagem 3/5: the construções.
    [ "list the construções", "estoque", 1, -> { get construcoes_path } ],
    [ "open a new construção's form", "estoque", 2, -> { get new_construcao_path } ],
    [ "save a construção", "estoque", 2, -> { post construcoes_path, params: { construcao: { situacao: "" } } } ],
    [ "rebuild a construção's form", "estoque", 2, -> { post montar_construcoes_path, params: { construcao: { situacao: "" } } } ],
    [ "open a construção", "estoque", 2, -> { get edit_construcao_path(construcao) } ],
    [ "change a construção", "estoque", 2, -> { patch construcao_path(construcao), params: { construcao: { preco_final: "40" } } } ],
    [ "trash a construção", "estoque", 3, -> { delete construcao_path(construcao) } ],
    # Dublagem 5a: seen with estoque ver; changed with atualizar_producao (below).
    [ "list the dublagens", "estoque", 1, -> { get dublagens_path } ],
    [ "open a material group's form", "estoque", 2, -> { get edit_grupo_material_path(GrupoMaterial.find_or_create_by!(nome: "Oxford")) } ],
    [ "set a material group's roles and attributes", "estoque", 2, -> { patch grupo_material_path(GrupoMaterial.find_or_create_by!(nome: "Oxford")), params: { grupo_material: { base: "1" } } } ],
    [ "see the trash", "lixeira", 1, -> { get lixeira_path } ],
    [ "restore from the trash", "lixeira", 2, -> { post restaurar_lixeira_path(tipo: "pecas", id: peca.tap { |p| p.excluir!(changed_by: "x") }.uuid) } ]
  ].freeze

  REQUISITOS.each do |descricao, area, nivel, requisicao|
    it "#{descricao}: needs #{area} ≥ #{nivel}" do
      entrar_com_funcao(niveis: { area => nivel - 1 })
      instance_exec(&requisicao)
      expect(response).to have_http_status(:forbidden)
      expect(response.body).to include("Sem permissão", area) if response.media_type == "text/html"
    end

    it "#{descricao}: allowed with #{area} = #{nivel}" do
      entrar_com_funcao(niveis: { area => nivel })
      instance_exec(&requisicao)
      expect(response).not_to have_http_status(:forbidden)
    end
  end

  describe "special actions" do
    it "downloading a size's DXF needs baixar_producao" do
      entrar_com_funcao(niveis: { "catalogo" => 3 })
      get download_tamanho_path(tamanho)
      expect(response).to have_http_status(:forbidden)
    end

    it "the Corte page's zip of DXFs needs baixar_producao" do
      entrar_com_funcao(niveis: { "pedidos" => 3 })
      get baixar_corte_pedido_path(pedido)
      expect(response).to have_http_status(:forbidden)
    end

    it "the Impressão page's zip of artes needs baixar_producao" do
      entrar_com_funcao(niveis: { "pedidos" => 3, "artes" => 3 })
      get baixar_impressao_pedido_path(pedido)
      expect(response).to have_http_status(:forbidden)
    end

    # Etapa 2.7c: the tecido's files for the RIP, as the DTF's.
    it "the tecido's files for the RIP need baixar_producao" do
      tecido = create(:pedido, tipo: "tecido", status: "confirmado")
      entrar_com_funcao(niveis: { "pedidos" => 3, "artes" => 3 })
      get tecido_arquivos_pedido_path(tecido)
      expect(response).to have_http_status(:forbidden)
      entrar_com_funcao(niveis: { "pedidos" => 1 }, acoes: %w[baixar_producao])
      get tecido_arquivos_pedido_path(tecido)
      expect(response.headers["Content-Disposition"]).to include("Impressao #{tecido.uuid.first(8)}.zip")
    end

    it "a production baixa, and its machine suggested (Máquinas 4/5a), need atualizar_producao" do
      entrar_com_funcao(niveis: { "pedidos" => 3 }, acoes: %w[baixar_producao])
      post pedido_baixas_path(pedido), params: { etapa: "corte", nivel: "pedido", medida: "1" }, as: :json
      expect(response).to have_http_status(:forbidden)
      get maquina_pedido_baixas_path(pedido, etapa: "corte"), as: :json
      expect(response).to have_http_status(:forbidden)
    end

    it "delivering a pedido and undoing a baixa need atualizar_producao" do
      p = pedido.tap { |x| x.update!(status: "confirmado") }
      feita = p.baixas_producao.create!(etapa: "corte", nivel: "linha", medida: 1, linhas: %w[a])
      entrar_com_funcao(niveis: { "pedidos" => 3 }, acoes: %w[baixar_producao])
      post entregar_pedido_path(p), as: :json
      expect(response).to have_http_status(:forbidden)
      delete pedido_baixa_path(p, feita)
      expect(response).to have_http_status(:forbidden)
      post gerar_reposicao_pedido_path(p)
      expect(response).to have_http_status(:forbidden)
    end

    # Dublagem 5a (decision 3a): the operator who gives the baixas runs the ordens.
    it "generating, marking done and cancelling an ordem de dublagem need atualizar_producao" do
      ordem = OrdemDublagem.create!(construcao: construcao, metros: 5)
      entrar_com_funcao(niveis: { "estoque" => 3 }, acoes: %w[baixar_producao])
      post dublagens_path, params: { construcao_uuid: construcao.uuid, metros: "5" }
      expect(response).to have_http_status(:forbidden)
      patch feita_dublagem_path(ordem), params: { metros: "5" }
      expect(response).to have_http_status(:forbidden)
      patch cancelar_dublagem_path(ordem)
      expect(response).to have_http_status(:forbidden)
      entrar_com_funcao(niveis: { "estoque" => 1 }, acoes: %w[atualizar_producao])
      patch cancelar_dublagem_path(ordem)
      expect(ordem.reload.status).to eq("cancelada")
    end

    # Painel 3/4a (Q9a): moving a stage in the queue is its own action.
    it "the impact window and a move in the queue need programar_producao" do
      entrar_com_funcao(niveis: { "pedidos" => 3 }, acoes: %w[atualizar_producao])
      get impacto_na_fila_path(setor: "impressao")
      expect(response).to have_http_status(:forbidden)
      post movimentos_da_fila_path, params: { setor: "impressao" }
      expect(response).to have_http_status(:forbidden)
      entrar_com_funcao(niveis: { "pedidos" => 1 }, acoes: %w[programar_producao])
      get impacto_na_fila_path(setor: "impressao")
      # Allowed: it answers that nothing was moved there.
      expect(response).to have_http_status(:unprocessable_content)
    end

    # Máquinas 3/5b (Q5a): the ⏸ on a lane, like a move in the queue.
    it "the Painel's stop window and saving it need programar_producao" do
      maquina = Maquina.new(nome: "Calandra 2").tap { |m| m.trabalhos.build(trabalho: "calandra", por_hora: 40) }.tap(&:save!)
      entrar_com_funcao(niveis: { "pedidos" => 3 }, acoes: %w[atualizar_producao])
      get nova_parada_no_painel_path(maquina: maquina.uuid, setor: "estamparia")
      expect(response).to have_http_status(:forbidden)
      post paradas_no_painel_path, params: { maquina: maquina.uuid, excecao: { nome: "X", data: Date.current.iso8601, etapa: "calandra" } }
      expect([ response.status, ExcecaoCalendario.count ]).to eq([ 403, 0 ])
      entrar_com_funcao(niveis: { "pedidos" => 1 }, acoes: %w[programar_producao])
      get nova_parada_no_painel_path(maquina: maquina.uuid, setor: "estamparia")
      expect(response).to have_http_status(:ok)
    end

    # Rede editável 2/2a (Q7a): the action alone edits the network — no
    # estoque level beyond ver; without it the page is read only.
    it "creating, saving and trashing a ligação need editar_rede_de_dublagens" do
      importar_rede_de_dublagens
      ligacao = LigacaoDublagem.first
      entrar_com_funcao(niveis: { "estoque" => 3 }, acoes: Autorizacao::ACOES - %w[editar_rede_de_dublagens])
      pedidos = [ -> { get new_rede_ligacao_path }, -> { post rede_ligacoes_path, params: { ligacao: { dubla: "antes" } } },
                  -> { patch rede_ligacao_path(ligacao), params: { ligacao: { dubla: "depois" } } }, -> { delete rede_ligacao_path(ligacao) } ]
      expect(pedidos.map { |pedido| instance_exec(&pedido) && response.status }.uniq).to eq([ 403 ])
      # Dublagem 5b1b: "Adicionar à rede" from a construção's card too.
      post rede_ligacoes_path, params: { origem: "construcao", ligacao: { dubla: "antes" } }, as: :json
      expect([ response.status, response.parsed_body["ok"] ]).to eq([ 403, false ])
      get rede_ligacao_path(ligacao)
      expect(Nokogiri::HTML(response.body).at_css("fieldset.ligacao-campos")["disabled"]).not_to be_nil
      expect(response.body).not_to include("Salvar", "+ Ligação")

      entrar_com_funcao(niveis: { "estoque" => 1 }, acoes: %w[editar_rede_de_dublagens])
      delete rede_ligacao_path(ligacao)
      expect(ligacao.reload).to be_excluido
    end

    # Rede editável 2/2b: the Situações card takes the same action alone.
    it "adding and renaming a situação need editar_rede_de_dublagens" do
      importar_rede_de_dublagens
      situacao = SituacaoDublagem.first
      entrar_com_funcao(niveis: { "estoque" => 3 }, acoes: Autorizacao::ACOES - %w[editar_rede_de_dublagens])
      pedidos = [ -> { post rede_situacoes_path, params: { situacao: { nome: "Nova" } } },
                  -> { patch rede_situacao_path(situacao), params: { situacao: { nome: "Outra" } } } ]
      expect(pedidos.map { |pedido| instance_exec(&pedido) && response.status }.uniq).to eq([ 403 ])

      entrar_com_funcao(niveis: { "estoque" => 1 }, acoes: %w[editar_rede_de_dublagens])
      patch rede_situacao_path(situacao), params: { situacao: { nome: "Outra" } }
      expect(situacao.reload.nome).to eq("Outra")
    end

    it "the Usuários page needs gerenciar_usuarios" do
      entrar_com_funcao(niveis: Autorizacao::AREAS.index_with { |a| Autorizacao.nivel_maximo(a) }, acoes: %w[baixar_producao])
      get usuarios_path
      expect(response).to have_http_status(:forbidden)
    end

    # Etapa 2.13 (2/3): who answers for an área of pendências is set with gerenciar_usuarios.
    it "setting the responsável of an área of pendências needs gerenciar_usuarios" do
      entrar_com_funcao(niveis: { "pedidos" => 3 }, acoes: %w[baixar_producao])
      patch responsavel_da_pendencia_path("preco"), params: { funcao_uuid: "" }
      expect(response).to have_http_status(:forbidden)
    end

    # Etapa 2.8 (2/5): a client's access is a password too — gerenciar_usuarios.
    it "a client's Acesso ao sistema needs gerenciar_usuarios" do
      client = create(:client)
      funcao = create(:funcao, :para_cliente)
      entrar_com_funcao(niveis: { "clientes" => 3 })
      get client_path(client)
      expect(response.body).not_to include("Acesso ao sistema")
      post usuarios_path, params: { usuario: { nome: "Bia", email_address: "bia@x.com", funcao_uuid: funcao.uuid, senha_provisoria: "provisoria-123", client_uuid: client.uuid } }
      expect(response).to have_http_status(:forbidden)
      entrar_com_funcao(niveis: { "clientes" => 1 }, acoes: %w[gerenciar_usuarios])
      get client_path(client)
      expect(response.body).to include("Acesso ao sistema")
    end

    # Etapa 2.8 (4a): aprovar_arte is the team's sending and registering, and a
    # cliente final's own answer — never the other side's.
    it "answering an approval in the system needs aprovar_arte and a cliente final" do
      cliente = arte.tap { |a| a.update!(client: client) }.client
      entrar_com_funcao(niveis: { "artes" => 3 }, acoes: %w[aprovar_arte])
      post arquivo_aprovar_no_sistema_path(arte)
      expect(response).to have_http_status(:forbidden)
      entrar_como(create(:vinculo, user: create(:user), client: cliente, funcao: create(:funcao, :para_cliente, niveis: { "artes" => 1 })).user)
      post arquivo_pedir_alteracao_path(arte), params: { recado: "x" }
      expect(response).to have_http_status(:forbidden)
    end

    it "sending for approval and registering one are the team's, even with aprovar_arte" do
      arte.update!(client: client)
      entrar_como(create(:vinculo, user: create(:user), client: client, funcao: create(:funcao, :para_cliente, niveis: { "artes" => 1 }, acoes: %w[aprovar_arte])).user)
      post arquivo_solicitacoes_path(arte)
      expect(response).to have_http_status(:forbidden)
      get new_arquivo_aprovacao_path(arte)
      expect(response).to have_http_status(:forbidden)
    end

    # Etapa 2.8 (4b): a cliente final uploads artes into his own artes; the
    # versions, the client and the cortes stay the team's even at his grid's most.
    it "versions, the client and the cortes are the team's, even for a client at his grid's most" do
      arte.update!(client: client, approved_version: create(:arquivo_version, arquivo: arte, version_number: 1))
      corte.moldes << create(:molde, client: client)
      client.update!(visibilidade: { "cortes" => true }) # he sees the corte: refused for being the team's, not a 404
      funcao = create(:funcao, :para_cliente, niveis: Autorizacao::NIVEL_MAXIMO_PARA_CLIENTE)
      entrar_como(create(:vinculo, user: create(:user), client: client, funcao: funcao).user)
      [
        -> { patch update_client_arquivo_path(arte), params: { client_uuid: "" } },
        -> { post upload_version_arquivo_path(arte) },
        -> { patch approve_version_arquivo_path(arte, version_uuid: arte.approved_version.uuid) },
        -> { post tornar_versao_arquivo_nome_arte_path(arte), params: { original_uuid: arte.uuid } },
        -> { patch update_giro_arquivo_path(corte), params: { giro: "180" } }
      ].each do |pedido|
        instance_exec(&pedido)
        expect(response).to have_http_status(:forbidden), "#{request.method} #{request.path} answered #{response.status}"
      end
      expect(arte.reload.client).to eq(client)
      create(:arquivo_version, arquivo: arte, version_number: 2)
      get arquivo_path(arte)
      expect(response.body).to include("Add a file")
      expect(response.body).not_to include("Upload New Version", "Usar esta versão", "Unlink client")
    end

    it "a cliente final's upload is his client's arte, never a corte" do
      funcao = create(:funcao, :para_cliente, niveis: Autorizacao::NIVEL_MAXIMO_PARA_CLIENTE)
      entrar_como(create(:vinculo, user: create(:user), client: client, funcao: funcao).user)
      post arquivos_path, params: { arquivo: { original_file: Rack::Test::UploadedFile.new(Rails.root.join("spec/fixtures/files/29-30.dxf"), "image/vnd.dxf") } },
                         headers: { "Accept" => "application/json" }
      expect(response).to have_http_status(:unprocessable_content)
      expect(response.parsed_body["error"]).to include("send cortes (DXF) to the factory")
    end

    # Etapa 2.8 (5/5): the client sends and takes back his draft; confirming
    # and returning it are the factory's, even at his grid's most.
    it "a cliente final sends his draft but never confirms or returns it; the team never sends" do
      rascunho = create(:pedido, client: client)
      rascunho.itens_pedido.create!(arquivo: arte)
      funcao = create(:funcao, :para_cliente, niveis: Autorizacao::NIVEL_MAXIMO_PARA_CLIENTE)
      entrar_como(create(:vinculo, user: create(:user), client: client, funcao: funcao).user)
      post confirmar_pedido_path(rascunho)
      expect(response).to have_http_status(:forbidden)
      post devolver_pedido_path(rascunho), params: { recado: "x" }
      expect(response).to have_http_status(:forbidden)
      get resumo_pedido_path(rascunho)
      expect(response.body).to include("Enviar para a fábrica")
      expect(response.body).not_to include("Confirmar pedido")
      entrar_com_funcao(niveis: { "pedidos" => 3 })
      post enviar_pedido_path(rascunho)
      expect(response).to have_http_status(:forbidden)
      post retirar_envio_pedido_path(rascunho)
      expect(response).to have_http_status(:forbidden)
      entrar_com_funcao(niveis: { "pedidos" => 1 })
      post devolver_pedido_path(rascunho), params: { recado: "x" }
      expect(response).to have_http_status(:forbidden)
      expect(rascunho.reload.status).to eq("rascunho")
    end

    # Etapa 2.14 (1/3): sending a client's montagem is Artes: editar, and the team's.
    it "sending a client's montagem needs artes: editar" do
      entrar_com_funcao(niveis: { "artes" => 1 })
      post recebidos_client_path(create(:client))
      expect(response).to have_http_status(:forbidden)
    end

    # Etapa 2.14 (3/3b): resolving a photo into an arte is Artes: editar, and the team's.
    it "resolving a montagem's photo needs artes: editar" do
      foto = create(:arquivo, category: "complemento", montagem: create(:arquivo, category: "complemento", extension: "cdr"))
      entrar_com_funcao(niveis: { "artes" => 1 })
      post arquivo_resolucao_path(foto)
      expect(response).to have_http_status(:forbidden)
      get artes_arquivo_resolucao_path(foto, format: :json), params: { molde_uuid: "x" }
      expect(response).to have_http_status(:forbidden)
    end

    # Etapa 2.14 (3/3b3): dispensing a photo or a montagem that does not extract is Artes: editar.
    it "dispensing a montagem's photo needs artes: editar" do
      foto = create(:arquivo, category: "complemento", montagem: create(:arquivo, category: "complemento", extension: "cdr"))
      entrar_com_funcao(niveis: { "artes" => 1 })
      post arquivo_dispensa_path(foto)
      expect(response).to have_http_status(:forbidden)
    end

    # Etapa 2.14 (3/3c2): sending the finished shoe's photo to an arte is Artes: editar.
    it "sending the finished shoe's photo needs artes: editar" do
      arte = create(:arquivo, category: "artes")
      entrar_com_funcao(niveis: { "artes" => 1 })
      post arquivo_tenis_pronto_path(arte)
      expect(response).to have_http_status(:forbidden)
    end

    # Etapa 2.14 (montagem vetorial): marking areas over a montagem's PDF is Artes: editar.
    it "marking areas of a montagem needs artes: editar" do
      montagem = create(:arquivo, category: "complemento", extension: "cdr")
      entrar_com_funcao(niveis: { "artes" => 1 })
      get new_arquivo_recorte_path(montagem)
      expect(response).to have_http_status(:forbidden)
      post arquivo_recortes_path(montagem), params: { areas: "[]" }
      expect(response).to have_http_status(:forbidden)
      post repetir_arquivo_recorte_path(montagem, "x")
      expect(response).to have_http_status(:forbidden)
    end

    # Etapa 2.14 (conversão): asking for a montagem's PDF is Artes: editar.
    it "asking for a montagem's PDF needs artes: editar" do
      entrar_com_funcao(niveis: { "artes" => 1 })
      post arquivo_pdf_path(create(:arquivo, extension: "cdr", category: "complemento"))
      expect(response).to have_http_status(:forbidden)
    end

    # Etapa 2.4: prices and costs are management's, not the factory floor's.
    it "pricing a molde needs ver_valores and catalogo: editar" do
      preco = -> { post molde_faixas_path(molde), params: { faixa: { tamanho_inicial: "20", tamanho_final: "30", preco_par: "9" } } }
      entrar_com_funcao(niveis: { "catalogo" => 3 })
      instance_exec(&preco)
      expect(response).to have_http_status(:forbidden)
      entrar_com_funcao(niveis: { "catalogo" => 1 }, acoes: %w[ver_valores])
      instance_exec(&preco)
      expect(response).to have_http_status(:forbidden)
      entrar_com_funcao(niveis: { "catalogo" => 2 }, acoes: %w[ver_valores])
      instance_exec(&preco)
      expect(molde.faixas_de_preco.sole.preco_par).to eq(9)
    end

    # Etapa 2.6c: the DTF's prices too — the client's, the etiqueta's, the pedido's.
    {
      "a client's DTF prices" => [ "clientes", -> { patch precos_dtf_client_path(create(:client)), params: { preco_metro_dtf: "9" } }, -> { Client.where(preco_metro_dtf: 9).exists? } ],
      "an etiqueta's agreed price" => [ "artes", -> { patch arquivo_preco_dtf_path(create(:arquivo, arte: Arte.novo_do_tipo("dtf"))), params: { preco_unidade_combinado: "9" } }, -> { Arquivo.where(preco_unidade_combinado: 9).exists? } ],
      "a DTF pedido's prices" => [ "pedidos", -> { patch dtf_precos_pedido_path(create(:pedido, tipo: "dtf")), params: { preco_metro: "9" } }, -> { Pedido.where(preco_metro: 9).exists? } ],
      # Etapa 2.7b: the tecido's — the client's print price, an item's prices.
      "a client's tecido price" => [ "clientes", -> { patch precos_tecido_client_path(create(:client)), params: { preco_impressao_metro_tecido: "9" } }, -> { Client.where(preco_impressao_metro_tecido: 9).exists? } ],
      "a tecido item's prices" => [ "pedidos", lambda {
        pedido = create(:pedido, tipo: "tecido")
        patch tecido_preco_item_pedido_path(pedido), params: { item_uuid: create(:item_pedido, pedido: pedido, metros: 1).uuid, preco_impressao_metro: "9" }
      }, -> { ItemPedido.where(preco_impressao_metro: 9).exists? } ]
    }.each do |descricao, (area, requisicao, gravou)|
      it "#{descricao} need ver_valores and #{area}: editar" do
        entrar_com_funcao(niveis: { area => 3 })
        instance_exec(&requisicao)
        expect(response).to have_http_status(:forbidden)
        entrar_com_funcao(niveis: { area => 1 }, acoes: %w[ver_valores])
        instance_exec(&requisicao)
        expect(response).to have_http_status(:forbidden)
        entrar_com_funcao(niveis: { area => 2 }, acoes: %w[ver_valores])
        instance_exec(&requisicao)
        expect(instance_exec(&gravou)).to be(true)
      end
    end

    # Etapa 2.7b: an item below the tecido's minimum waits for this action.
    it "approving a tecido item below the minimum needs aprovar_abaixo_do_minimo and pedidos: editar" do
      (Empresa.atual || create(:empresa)).update!(metragem_minima_tecido: 10)
      pedido = create(:pedido, tipo: "tecido")
      item = create(:item_pedido, pedido: pedido, metros: 4)
      entrar_com_funcao(niveis: { "pedidos" => 3 }, acoes: %w[ver_valores])
      post tecido_aprovar_minimo_pedido_path(pedido), params: { item_uuid: item.uuid }
      expect(response).to have_http_status(:forbidden)
      entrar_com_funcao(niveis: { "pedidos" => 1 }, acoes: %w[aprovar_abaixo_do_minimo])
      post tecido_aprovar_minimo_pedido_path(pedido), params: { item_uuid: item.uuid }
      expect(response).to have_http_status(:forbidden)
      entrar_com_funcao(niveis: { "pedidos" => 2 }, acoes: %w[aprovar_abaixo_do_minimo])
      post tecido_aprovar_minimo_pedido_path(pedido), params: { item_uuid: item.uuid }
      expect(item.reload.minimo_aprovado?).to be(true)
    end

    it "the molde's prices, the pedido's values and the arte's cost per pair show only with ver_valores" do
      p = pedido
      create(:item_pedido, :com_preco, pedido: p)
      m = p.itens_pedido.sole.arquivo.molde
      entrar_com_funcao(niveis: { "pedidos" => 3, "catalogo" => 3, "artes" => 3 })
      [ molde_path(m), resumo_pedido_path(p), arquivo_path(p.itens_pedido.sole.arquivo) ].each do |caminho|
        get caminho
        expect(response.body).not_to include("molde-precos", "pedido-valores", "arte-custo-por-par")
      end
      entrar_com_funcao(niveis: { "pedidos" => 1, "catalogo" => 1, "artes" => 1 }, acoes: %w[ver_valores])
      expect([ molde_path(m), resumo_pedido_path(p), arquivo_path(p.itens_pedido.sole.arquivo) ].map { |caminho| get(caminho) && response.body })
        .to match([ include('id="molde-precos"'), include('id="pedido-valores"'), include('id="arte-custo-por-par"') ])
    end

    it "the production parameters are the dono's only, whatever the grid says" do
      entrar_com_funcao(niveis: Autorizacao::AREAS.index_with { |a| Autorizacao.nivel_maximo(a) }, acoes: Autorizacao::ACOES)
      get edit_parametros_path
      expect(response).to have_http_status(:forbidden)
    end

    # Painel 2/4a: the turnos, the calendar and the rhythm, like the parameters.
    # Máquinas 3/5a (Q5a): creating a stop and "voltou a funcionar" are who
    # programs the production's (below); removing one and the holidays stay here.
    it "the turnos, the calendar and the rhythm are the dono's only, whatever the grid says" do
      turno = Turno.create!(nome: "Manhã", inicio: "06:00", fim: "14:00", dias: [ 1 ])
      excecao = ExcecaoCalendario.create!(data: Date.new(2026, 11, 13), nome: "Recesso")
      entrar_com_funcao(niveis: Autorizacao::AREAS.index_with { |a| Autorizacao.nivel_maximo(a) }, acoes: Autorizacao::ACOES)
      pedidos = [
        -> { get parametros_turnos_path }, -> { post parametros_turnos_path, params: { turno: { nome: "Tarde" } } },
        -> { patch parametros_turno_path(turno), params: { turno: { nome: "X" } } }, -> { delete parametros_turno_path(turno) },
        -> { delete parametros_excecao_path(excecao) },
        -> { post feriado_parametros_excecoes_path, params: { data: "2026-11-20", confirmado: "1" } },
        -> { get edit_parametros_ritmos_path }, -> { patch parametros_ritmos_path, params: { ritmos: {} } },
        # Primeiros passos 2/6b: what the factory produces.
        -> { patch parametros_producao_path, params: { tipo: "dtf", ligado: "0" } },
        # Primeiros passos 3/6: only the dono erases the sample data.
        -> { delete exemplo_path }, -> { post exemplo_path },
        # Primeiros passos 2/6a (Q2a): the wizard is the dono's.
        -> { get assistente_path }, -> { get passo_do_assistente_path("produz") },
        -> { patch passo_do_assistente_path("produz"), params: { assistente: { tipos: %w[dtf] } } }, -> { post assistente_depois_path }
      ]
      expect(pedidos.map { |pedido| instance_exec(&pedido) && response.status }.uniq).to eq([ 403 ])
      expect([ turno.reload.nome, ExcecaoCalendario.count, RitmoProducao.count ]).to eq([ "Manhã", 1, 0 ])
    end

    # Primeiros passos 5/6a: the welcome screen is the team's, never a cliente final's.
    it "the welcome screen is the team's: a cliente final gets a 403" do
      funcao = create(:funcao, :para_cliente, niveis: Autorizacao::NIVEL_MAXIMO_PARA_CLIENTE)
      entrar_como(create(:vinculo, user: create(:user), client: client, funcao: funcao).user)
      get boas_vindas_path
      expect(response).to have_http_status(:forbidden)
    end

    # Primeiros passos 5/6b: the tour is the team's, never a cliente final's.
    it "the tour is the team's: a cliente final gets a 403" do
      funcao = create(:funcao, :para_cliente, niveis: Autorizacao::NIVEL_MAXIMO_PARA_CLIENTE)
      entrar_como(create(:vinculo, user: create(:user), client: client, funcao: funcao).user)
      get passeio_path
      post passeio_path
      expect(response).to have_http_status(:forbidden)
    end

    # Primeiros passos 6/6: the page tours are the team's, never a cliente final's.
    it "marking a tour seen is the team's: a cliente final gets a 403" do
      funcao = create(:funcao, :para_cliente, niveis: Autorizacao::NIVEL_MAXIMO_PARA_CLIENTE)
      entrar_como(create(:vinculo, user: create(:user), client: client, funcao: funcao).user)
      post tours_path, params: { parte: "painel" }
      expect(response).to have_http_status(:forbidden)
    end

    it "a stop is created and ended by who programs the production, not removed" do
      parada = ExcecaoCalendario.create!(data: Date.current, nome: "Calandra parada", etapa: "calandra")
      entrar_com_funcao(niveis: { "pedidos" => 1 })
      post parametros_excecoes_path, params: { excecao: { nome: "X", data: Date.current.iso8601 } }
      patch voltou_parametros_excecao_path(parada)
      expect([ response.status, ExcecaoCalendario.count, parada.reload.voltou_em ]).to eq([ 403, 1, nil ])

      entrar_com_funcao(niveis: { "pedidos" => 1 }, acoes: [ "programar_producao" ])
      post parametros_excecoes_path, params: { excecao: { nome: "Recesso", data: (Date.current + 30).iso8601 } }
      expect([ response, ExcecaoCalendario.count ]).to match([ redirect_to(painel_path), 2 ])
      patch voltou_parametros_excecao_path(parada)
      expect(parada.reload.voltou_em).to be_present
      delete parametros_excecao_path(ExcecaoCalendario.find_by!(nome: "Recesso"))
      expect([ response.status, ExcecaoCalendario.count ]).to eq([ 403, 2 ])
    end

    # Máquinas 1/5: the machines, like the rest of Parâmetros.
    it "the machines are the dono's only, whatever the grid says" do
      maquina = Maquina.new(nome: "Calandra 2").tap { |m| m.trabalhos.build(trabalho: "calandra", por_hora: 40) }.tap(&:save!)
      entrar_com_funcao(niveis: Autorizacao::AREAS.index_with { |a| Autorizacao.nivel_maximo(a) }, acoes: Autorizacao::ACOES)
      pedidos = [
        -> { get parametros_maquinas_path }, -> { get new_parametros_maquina_path }, -> { get edit_parametros_maquina_path(maquina) },
        -> { post parametros_maquinas_path, params: { maquina: { nome: "X" } } },
        -> { patch parametros_maquina_path(maquina), params: { maquina: { nome: "X" } } }, -> { delete parametros_maquina_path(maquina) }
      ]
      expect(pedidos.map { |pedido| instance_exec(&pedido) && response.status }.uniq).to eq([ 403 ])
      expect([ maquina.reload.nome, maquina.excluido?, Maquina.count ]).to eq([ "Calandra 2", false, 1 ])
    end

    it "the Funções page is the dono's only, whatever the grid says" do
      entrar_com_funcao(niveis: Autorizacao::AREAS.index_with { |a| Autorizacao.nivel_maximo(a) }, acoes: Autorizacao::ACOES)
      get funcoes_path
      expect(response).to have_http_status(:forbidden)
    end

    # Etapa 2.8 (3a): the default visibility grants, like Funções — the dono's.
    it "the default Visibilidade is the dono's only, whatever the grid says" do
      entrar_com_funcao(niveis: Autorizacao::AREAS.index_with { |a| Autorizacao.nivel_maximo(a) }, acoes: Autorizacao::ACOES)
      get edit_visibilidade_path
      expect(response).to have_http_status(:forbidden)
      patch visibilidade_path, params: { tipos: { cortes: "1" } }
      expect(response).to have_http_status(:forbidden)
    end

    # Etapa 2.8 (3a): a client's exceptions go with its accesses — gerenciar_usuarios.
    it "a client's visibility exceptions need gerenciar_usuarios" do
      excecao = -> { patch visibilidade_client_path(client), params: { tipos: { cortes: "1" } } }
      entrar_com_funcao(niveis: { "clientes" => 3 })
      instance_exec(&excecao)
      expect(response).to have_http_status(:forbidden)
      get client_path(client)
      expect(response.body).not_to include("Visibilidade para o cliente")
      entrar_com_funcao(niveis: { "clientes" => 1 }, acoes: %w[gerenciar_usuarios])
      instance_exec(&excecao)
      expect(client.reload.visibilidade).to eq({ "cortes" => true })
    end
  end

  describe "JSON endpoints" do
    it "answer 403 with the requirement in JSON" do
      entrar_com_funcao
      post adicionar_item_pedidos_path, params: { arquivo_uuid: arte.uuid }, as: :json
      expect(response).to have_http_status(:forbidden)
      expect(response.parsed_body).to eq("ok" => false, "error" => "No permission: needs pedidos: editar")
    end
  end

  describe "the gallery" do
    it "lists only the categories the função can see" do
      create(:arquivo, category: "artes", filename: "so-arte")
      create(:arquivo, :corte, filename: "so-corte")
      entrar_com_funcao(niveis: { "catalogo" => 1 })
      get arquivos_path
      expect(response.body).to include("so-corte")
      expect(response.body).not_to include("so-arte")
    end

    it "batch-deletes only what the função may delete, reporting the rest" do
      a, c = arte, corte
      entrar_com_funcao(niveis: { "artes" => 3, "catalogo" => 1 })
      delete batch_destroy_arquivos_path, params: { ids: [ a.uuid, c.uuid ] }, as: :json
      expect(response.parsed_body).to eq("destroyed" => 1, "errors" => [ { "uuid" => c.uuid, "error" => "no permission to delete it" } ])
      expect([ a.reload.excluido?, c.reload.excluido? ]).to eq([ true, false ])
    end
  end

  describe "what the screens show" do
    it "the menu lists only visible áreas; Funções only for the dono" do
      entrar_com_funcao(niveis: { "pedidos" => 1, "artes" => 1 })
      get pedidos_path
      nav = response.body[/<nav class="[^"]*header-nav[^"]*"[^>]*>.*?<\/nav>/m]
      expect(nav).to include("Pedidos")
      expect(nav).not_to include("Clientes", "Modelos", "Materiais", "Lixeira", "Funções")
    end

    it "read-only users see no create/edit/delete buttons" do
      create(:peca, nome: "Lateral")
      entrar_com_funcao(niveis: { "catalogo" => 1 })
      get pecas_path
      expect(response.body).to include("Lateral")
      expect(response.body).not_to include("New Peça", ">Edit<", "Delete")
    end

    it "an arte page shows its edit controls only to who may edit it" do
      entrar_com_funcao(niveis: { "artes" => 1 })
      get arquivo_path(arte)
      expect(response.body).not_to include("btn-edit", "Upload New Version", "Delete Arquivo", "Download Original")
    end

    it "flags on <body> hide the broadcast-rendered card controls" do
      entrar_com_funcao(niveis: { "artes" => 1 })
      get arquivos_path
      expect(response.body).to include('data-pode-adicionar-ao-pedido="false"', 'data-pode-excluir-arquivos="false"')
    end

    it "a pedido is read-only without pedidos: editar" do
      p = pedido
      entrar_com_funcao(niveis: { "pedidos" => 1 })
      get resumo_pedido_path(p)
      expect(response.body).not_to include("Confirmar pedido", "Excluir rascunho")
    end

    it "the trash hides Restore from who can only see it" do
      peca.excluir!(changed_by: "x")
      entrar_com_funcao(niveis: { "lixeira" => 1 })
      get lixeira_path
      expect(response.body).to include(peca.nome)
      expect(response.body).not_to include("Restore")
    end
  end
end
