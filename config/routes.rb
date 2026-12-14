Rails.application.routes.draw do
  resource :session, only: %i[new create destroy]
  get "configuracao" => "configuracao#new", as: :configuracao
  post "configuracao" => "configuracao#create"
  resources :usuarios, only: %i[index new create edit update], param: :uuid do
    member do
      post :redefinir_senha
      post :desativar
      post :reativar
    end
  end
  resource :senha, only: %i[edit update]
  resources :funcoes, only: %i[index create destroy], param: :uuid do
    collection { patch :atualizar }
  end
  # What a cliente final sees by default, by kind (Etapa 2.8, 3a).
  # Primeiros passos 3/6: show/hide the sample data, and the dono erases it.
  resources :tours, only: :create
  resource :passeio, only: %i[show create], controller: "passeio"
  resource :exemplo, only: %i[create update destroy], controller: "exemplo"
  resource :visibilidade, only: %i[edit update], controller: "visibilidade_padrao"
  # The dono's production parameters (Etapa 2.2, 1/3).
  resource :parametros, only: %i[edit update], controller: "parametros_empresa"
  # Painel 2/4a (decided 05/11/2026): the turnos and the calendar on one
  # page, the rhythm per type × stage on another — the dono's, like the rest.
  scope "parametros", as: "parametros" do
    resources :turnos, only: %i[index create update destroy], param: :uuid
    resources :excecoes, only: %i[create destroy], param: :uuid, controller: "excecoes_calendario" do
      collection { post :feriado }
      # Máquinas 3/5a: a stop came back to work.
      member { patch :voltou }
    end
    resource :ritmos, only: %i[edit update], controller: "ritmos_producao"
    # Primeiros passos 2/6b: "O que produzimos", a switch per kind.
    resource :producao, only: :update, controller: "tipos_produzidos"
    # Máquinas 1/5 (decided 20/11/2026): the machines and what each one does.
    resources :maquinas, only: %i[index new create edit update destroy], param: :uuid
  end
  get "lixeira" => "lixeira#index", as: :lixeira
  post "lixeira/:tipo/:id/restaurar" => "lixeira#restaurar", as: :restaurar_lixeira,
       constraints: { tipo: /arquivos|pedidos|clients|moldes|pecas|funcoes|construcoes|turnos|ligacoes_dublagem|maquinas/ }
  get "up" => "rails/health#show", as: :rails_health_check

  resources :tamanhos, only: [] do
    member do
      get :download
      get :preview
    end
    collection do
      get :for_cascade
    end
  end

  resources :solicitacoes_aprovacao, only: [], param: :uuid, as: :solicitacoes do
    member { post :cancelar }
  end
  resources :aprovacoes, only: [], param: :uuid do
    member do
      post :cancelar
      get :anexo
    end
  end

  resources :arquivos, only: %i[index create show destroy] do
    # Etapa 2.14: the montagem's PDF (download, and ask to make it).
    resource :pdf, only: %i[show create], controller: "pdfs_da_montagem"
    # Etapa 2.14 (montagem vetorial): areas marked over the PDF become photos.
    resources :recortes, only: %i[new create], controller: "recortes_da_montagem", param: :uuid do
      member { post :repetir }
    end
    # Etapa 2.14 (3/3b): a photo of the montagem becomes an approved arte.
    resource :resolucao, only: :create, controller: "resolucoes_de_foto" do
      get :artes
    end
    # Etapa 2.14 (3/3c2): the finished shoe's photo, sent to the arte.
    resource :tenis_pronto, only: :create, controller: "tenis_prontos"
    # Etapa 2.14 (3/3b3): dispenses a leftover photo, or a montagem that does not extract.
    resource :dispensa, only: :create, controller: "dispensas_de_foto"
    # Referência + Nome of an arte (Etapa 1.1, 5/5).
    resource :nome_arte, only: :update, controller: "nomes_arte" do
      post :tornar_versao
    end
    # The arte's files, one per part × size (Etapa 1.2, 2/3).
    resource :arte, only: [], controller: "arte_arquivos" do
      post :acrescentar
      post :trazer
      post :separar
      post :tornar_piloto
      post :voltar_para_producao
      patch :definir_lado
    end
    # Etapa 2.5a: the arte's kind and the coleção geral.
    resource :tipo_da_arte, only: :update, controller: "tipos_da_arte" do
      patch :catalogo
      # Etapa 2.5b: a cor lisa's optional material.
      patch :material
      # Etapa 2.6a: a DTF's own space between copies on the film.
      patch :espacamento
      # 16/10/2026: a DTF turns 90° on the film only when marked.
      patch :giro
    end
    # Etapa 2.6c: a DTF size's agreed unit price.
    resource :preco_dtf, only: :update, controller: "precos_da_etiqueta"
    resources :aprovacoes, only: %i[new create]
    resources :solicitacoes_aprovacao, only: :create, as: :solicitacoes
    # The cliente final's own answer (Etapa 2.8, 4a).
    post :aprovar_no_sistema, to: "resposta_do_cliente#aprovar"
    post :pedir_alteracao, to: "resposta_do_cliente#pedir_alteracao"
    member do
      patch :update_time
      patch :update_client
      patch :update_molde
      patch :update_tamanho
      patch :update_tipo_corte
      patch :update_giro
      post :add_molde
      delete :remove_molde
      get :preview
      get :composicao
      get :processamento
      get :busca_tamanho
      get :preparacao_tamanhos
      get :download
      post :upload_version
      patch :approve_version
      get :version_preview
      patch :configure_layers
      patch :organize
      post :redetectar_tamanhos
    end
    collection do
      delete :batch_destroy
      # Etapa 1.2 (2/3, parte 3): the upload's grouping, before anything is sent.
      post :agrupamento, to: "agrupamentos_upload#create"
    end
  end

  # The empty arte a group of the upload goes into (Etapa 1.2, 2/3 parte 3).
  resources :artes, only: :create, param: :uuid

  resources :clients, only: %i[show index create update destroy] do
    collection do
      get :search
    end
    # Etapa 2.8 (3a): this client's exceptions to the default visibility.
    member do
      patch :visibilidade, to: "visibilidade_do_cliente#update"
      # Etapa 2.6c: the DTF prices agreed with this client.
      patch :precos_dtf, to: "precos_dtf_do_cliente#update"
      # Etapa 2.7b: the tecido's print price agreed with him.
      patch :precos_tecido, to: "precos_tecido_do_cliente#update"
      # Etapa 2.14 (1/3): the montagem (.cdr/.ai) he sent, kept as complemento.
      post :recebidos, to: "recebidos_do_cliente#create"
    end
  end

  # Official list, read only (Etapa 1.1, 3/5).
  resources :modelos, only: %i[index show] do
    collection do
      get :search
    end
  end

  resources :pecas, only: %i[index new create edit update destroy] do
    collection do
      get :search
      get :for_cascade
    end
  end

  resources :moldes, only: %i[index show create update destroy] do
    collection do
      get :search
      get :for_client
    end
    member do
      patch :update_peca_config
      post :adicionar_parte
      delete :remover_parte
    end
    # Etapa 2.4: the molde's price per pair by band of the grade.
    resources :faixas, controller: "faixas_de_preco", only: %i[create update destroy]
  end

  resources :materiais, only: %i[index new create update] do
    collection do
      get :grupos
      get :cores
      get :search
      post :create_grupo
      post :create_cor
    end
  end

  # Dublagem 1/5: each group as a family — roles, printing, attributes asked.
  resources :grupo_materiais, path: "grupos-de-material", only: %i[index edit update]
  # Dublagem 2/5: the network, read only (in the database since rede editável 1/2).
  get "rede-de-dublagens", to: "rede_de_dublagens#show", as: :rede_de_dublagens
  # Rede editável 2/2a: one page per ligação — create, save, trash.
  scope "rede-de-dublagens", as: :rede do
    resources :ligacoes, controller: "ligacoes_dublagem", only: %i[new create show update destroy]
    # Rede editável 2/2b: the Situações card on the rede's page.
    resources :situacoes, controller: "situacoes_dublagem", only: %i[create update]
  end
  # Dublagem 3/5: the saved dublados — layers, ligantes, suggested and final price.
  resources :construcoes, only: %i[index new create edit update destroy] do
    collection { post :montar }
  end
  # Dublagem 5a: the ordens de dublagem — open, generated, done, cancelled.
  resources :dublagens, controller: "ordens_dublagem", only: %i[index create] do
    member do
      patch :feita
      patch :cancelar
    end
  end

  resources :movimentos, only: %i[index new create]

  # Etapa 2.5b: every cor lisa — the chart and the table.
  resources :cores, only: :index

  # Painel 1/4 (04/11/2026): pedidos × stages; a pedido's items for the
  # expansion (its row alone went with 2/4b: the page refreshes whole).
  # Primeiros passos 2/6a: the first-run wizard, a step at a time.
  get "assistente", to: "assistente#show", as: :assistente
  get "boas_vindas", to: "boas_vindas#show", as: :boas_vindas
  post "assistente/depois", to: "assistente#depois", as: :assistente_depois
  get "assistente/:passo", to: "assistente#passo", as: :passo_do_assistente
  patch "assistente/:passo", to: "assistente#salvar"
  # Etapa 2.13 (1/3): everything pending in the unconfirmed pedidos.
  get "pendencias", to: "pendencias#index", as: :pendencias
  patch "pendencias/responsaveis/:area", to: "pendencias#responsavel", as: :responsavel_da_pendencia
  get "painel", to: "paineis#show", as: :painel
  get "painel/pedidos/:uuid/itens", to: "paineis#itens", as: :itens_do_painel
  get "painel/fila/impacto", to: "movimentos_da_fila#impacto", as: :impacto_na_fila
  post "painel/fila/movimentos", to: "movimentos_da_fila#create", as: :movimentos_da_fila
  # Máquinas 3/5b: the ⏸ on a machine's lane — the new stop's window and saving it.
  get "painel/paradas/nova", to: "paradas_no_painel#new", as: :nova_parada_no_painel
  post "painel/paradas", to: "paradas_no_painel#create", as: :paradas_no_painel
  # The tecido pedidos' own list (20/10/2026); before resources so "tecido" isn't a uuid.
  get "pedidos/tecido", to: "lista_pedidos_tecido#index", as: :pedidos_tecido
  resources :pedidos, param: :uuid, only: %i[index show create update destroy] do
    collection do
      post :adicionar_item
      get :artes_para_adicionar
    end
    # Etapa 2.2 (2/3): the factory's baixa of a production stage.
    resources :baixas, only: %i[create destroy], controller: "baixas_producao" do
      get :maquina, on: :collection
    end
    member do
      delete :remover_item
      patch :atualizar_item
      patch :alternar_peca
      get :corte
      get :baixar_corte
      get :impressao
      get :baixar_impressao
      # Etapa 2.2 (2/3): the pages of the stages without one of their own.
      get "etapas/:etapa", action: :etapa, as: :etapa
      # Etapa 2.2 (3/3): "Marcar como entregue".
      post :entregar
      # Etapa 2.2 (4/4): sends the open reposição to production early.
      post :gerar_reposicao
      post :confirmar
      # Etapa 2.8 (5/5): the client sends his draft and may take it back; the
      # team returns it with a note.
      post :enviar, to: "envios_pedido#enviar"
      post :retirar_envio, to: "envios_pedido#retirar"
      post :devolver, to: "envios_pedido#devolver"
      # Etapa 2.6b1: a DTF draft's delivery, extra rows and client.
      patch :dtf, to: "pedidos_dtf#update"
      patch "dtf/fileiras", to: "pedidos_dtf#fileiras", as: :dtf_fileiras
      # Etapa 2.7a: a tecido draft's client and its items.
      patch :tecido, to: "pedidos_tecido#update"
      # Etapa 2.3d1: any draft's fabric owner and paper / DTF film.
      patch :materiais, to: "materiais_do_pedido#update"
      patch "tecido/item", to: "pedidos_tecido#item", as: :tecido_item
      # Etapa 2.7b: an item's edited prices and its approval below the minimum.
      patch "tecido/preco_item", to: "precos_do_pedido_tecido#item", as: :tecido_preco_item
      post "tecido/aprovar_minimo", to: "minimo_do_tecido#aprovar", as: :tecido_aprovar_minimo
      # Repeating a tecido pedido as a new draft (20/10/2026).
      get :repetir, to: "repeticoes_pedido_tecido#new"
      post :repetir, to: "repeticoes_pedido_tecido#create"
      # Etapa 2.6c: how it is charged and its edited prices.
      patch "dtf/precos", to: "precos_do_pedido_dtf#update", as: :dtf_precos
      patch "dtf/preco_linha", to: "precos_do_pedido_dtf#linha", as: :dtf_preco_linha
      # Etapa 2.6b2: its production page and the files for the RIP.
      get "dtf/producao/:etapa", to: "producao_dtf#show", as: :producao_dtf
      get "dtf/arquivo", to: "producao_dtf#arquivo", as: :dtf_arquivo
      get "dtf/arquivos", to: "producao_dtf#arquivos", as: :dtf_arquivos
      get "dtf/girados", to: "producao_dtf#preparados", as: :dtf_girados
      get "tecido/producao/:etapa", to: "producao_tecido#show", as: :producao_tecido
      get "tecido/arquivo", to: "producao_tecido#arquivo", as: :tecido_arquivo
      get "tecido/arquivos", to: "producao_tecido#arquivos", as: :tecido_arquivos
      get "tecido/compactados", to: "producao_tecido#preparados", as: :tecido_compactados
      get :resumo
      # Painel 1/4: the delivery date promised to the client, also after confirming.
      patch :prazo, to: "prazos_do_pedido#update"
    end
  end

  root "arquivos#index"

  match "/.well-known/*path", via: :all, to: proc { |_| [ 204, {}, [] ] }
end
