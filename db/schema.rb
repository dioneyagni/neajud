# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_14_120000) do
  create_table "alteracoes_arte", force: :cascade do |t|
    t.string "uuid", null: false
    t.integer "arte_id", null: false
    t.integer "arquivo_id", null: false
    t.integer "arquivo_version_id", null: false
    t.json "arquivo_version_ids", default: [], null: false
    t.integer "user_id", null: false
    t.text "recado", null: false
    t.datetime "cancelada_em"
    t.integer "cancelada_por_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["arquivo_id"], name: "index_alteracoes_arte_on_arquivo_id"
    t.index ["arquivo_version_id"], name: "index_alteracoes_arte_on_arquivo_version_id"
    t.index ["arte_id"], name: "index_alteracoes_arte_on_arte_id"
    t.index ["user_id"], name: "index_alteracoes_arte_on_user_id"
    t.index ["uuid"], name: "index_alteracoes_arte_on_uuid", unique: true
  end

  create_table "alteracoes_da_maquina", force: :cascade do |t|
    t.string "uuid", null: false
    t.integer "maquina_id", null: false
    t.integer "user_id"
    t.text "texto", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["maquina_id"], name: "index_alteracoes_da_maquina_on_maquina_id"
    t.index ["user_id"], name: "index_alteracoes_da_maquina_on_user_id"
    t.index ["uuid"], name: "index_alteracoes_da_maquina_on_uuid", unique: true
  end

  create_table "alteracoes_da_rede", force: :cascade do |t|
    t.string "uuid", null: false
    t.string "registro_type", null: false
    t.integer "registro_id", null: false
    t.integer "user_id"
    t.text "texto", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["registro_type", "registro_id"], name: "index_alteracoes_da_rede_on_registro"
    t.index ["user_id"], name: "index_alteracoes_da_rede_on_user_id"
    t.index ["uuid"], name: "index_alteracoes_da_rede_on_uuid", unique: true
  end

  create_table "aprovacoes_arte", force: :cascade do |t|
    t.string "uuid", null: false
    t.integer "arquivo_id", null: false
    t.integer "arquivo_version_id", null: false
    t.integer "user_id", null: false
    t.string "canal", null: false
    t.string "canal_detalhe"
    t.text "observacao"
    t.date "aprovado_em", null: false
    t.string "anexo_arquivo"
    t.string "anexo_nome"
    t.string "anexo_tipo"
    t.datetime "cancelada_em"
    t.integer "cancelada_por_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "arte_id", null: false
    t.json "arquivo_version_ids", default: [], null: false
    t.index ["arquivo_id"], name: "index_aprovacoes_arte_on_arquivo_id"
    t.index ["arquivo_version_id"], name: "index_aprovacoes_arte_on_arquivo_version_id"
    t.index ["arte_id"], name: "index_aprovacoes_arte_on_arte_id"
    t.index ["user_id"], name: "index_aprovacoes_arte_on_user_id"
    t.index ["uuid"], name: "index_aprovacoes_arte_on_uuid", unique: true
  end

  create_table "arquivo_image_metadata", force: :cascade do |t|
    t.integer "arquivo_version_id", null: false
    t.string "colorspace"
    t.string "colorspace_error"
    t.string "icc_profile"
    t.boolean "has_spots", default: false
    t.integer "width_px"
    t.integer "height_px"
    t.float "dpi"
    t.json "metadata"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["arquivo_version_id"], name: "idx_stamp_image_metadata_on_version", unique: true
    t.index ["arquivo_version_id"], name: "index_arquivo_image_metadata_on_arquivo_version_id"
  end

  create_table "arquivo_moldes", force: :cascade do |t|
    t.integer "arquivo_id", null: false
    t.integer "molde_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["arquivo_id", "molde_id"], name: "index_arquivo_moldes_on_arquivo_id_and_molde_id", unique: true
    t.index ["arquivo_id"], name: "index_arquivo_moldes_on_arquivo_id"
    t.index ["molde_id"], name: "index_arquivo_moldes_on_molde_id"
  end

  create_table "arquivo_time_logs", force: :cascade do |t|
    t.string "uuid", null: false
    t.integer "arquivo_id", null: false
    t.integer "previous_seconds", null: false
    t.integer "new_seconds", null: false
    t.string "changed_by"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "user_id"
    t.index ["arquivo_id"], name: "index_arquivo_time_logs_on_arquivo_id"
    t.index ["user_id"], name: "index_arquivo_time_logs_on_user_id"
    t.index ["uuid"], name: "index_arquivo_time_logs_on_uuid", unique: true
  end

  create_table "arquivo_versions", force: :cascade do |t|
    t.integer "arquivo_id", null: false
    t.integer "version_number", null: false
    t.string "uuid", null: false
    t.string "filename", null: false
    t.string "extension", null: false
    t.string "mime_type", null: false
    t.string "original_file", null: false
    t.string "preview_file"
    t.string "status", default: "pending", null: false
    t.boolean "approved", default: false, null: false
    t.string "category"
    t.text "category_notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.float "lab_l"
    t.float "lab_a"
    t.float "lab_b"
    t.string "cor_hex"
    t.index ["arquivo_id", "version_number"], name: "index_arquivo_versions_on_arquivo_id_and_version_number", unique: true
    t.index ["arquivo_id"], name: "index_arquivo_versions_on_arquivo_id"
    t.index ["uuid"], name: "index_arquivo_versions_on_uuid", unique: true
  end

  create_table "arquivo_vinculo_logs", force: :cascade do |t|
    t.integer "arquivo_id", null: false
    t.integer "from_molde_id"
    t.string "from_molde_nome"
    t.integer "to_molde_id"
    t.string "to_molde_nome", null: false
    t.integer "peca_id"
    t.integer "pedido_id"
    t.string "changed_by"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "user_id"
    t.string "uuid", null: false
    t.index ["arquivo_id"], name: "index_arquivo_vinculo_logs_on_arquivo_id"
    t.index ["from_molde_id"], name: "index_arquivo_vinculo_logs_on_from_molde_id"
    t.index ["peca_id"], name: "index_arquivo_vinculo_logs_on_peca_id"
    t.index ["pedido_id"], name: "index_arquivo_vinculo_logs_on_pedido_id"
    t.index ["to_molde_id"], name: "index_arquivo_vinculo_logs_on_to_molde_id"
    t.index ["user_id"], name: "index_arquivo_vinculo_logs_on_user_id"
    t.index ["uuid"], name: "index_arquivo_vinculo_logs_on_uuid", unique: true
  end

  create_table "arquivos", force: :cascade do |t|
    t.string "uuid", null: false
    t.string "filename", null: false
    t.string "extension", null: false
    t.string "mime_type", null: false
    t.integer "estimated_seconds", default: 0
    t.integer "annotated_seconds"
    t.string "batch_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "category"
    t.text "category_notes"
    t.integer "approved_version_id"
    t.string "modelo_nome", default: "Novo Modelo"
    t.string "peca_nome", default: "Nova Peça"
    t.boolean "organized", default: false, null: false
    t.string "organize_error"
    t.integer "client_id"
    t.integer "modelo_id"
    t.integer "peca_id"
    t.integer "molde_id"
    t.integer "tamanho_id"
    t.string "tipo_corte"
    t.datetime "deleted_at"
    t.integer "deleted_by_id"
    t.datetime "restored_at"
    t.integer "restored_by_id"
    t.datetime "buscando_tamanho_desde"
    t.datetime "preparando_tamanhos_desde"
    t.integer "referencia_id"
    t.string "nome"
    t.string "tipo_grade"
    t.integer "arte_id"
    t.string "tamanho_rotulo"
    t.string "papel", default: "producao", null: false
    t.string "lado"
    t.string "giro"
    t.json "encaixe_dtf"
    t.decimal "preco_unidade_calculado", precision: 10, scale: 2
    t.decimal "preco_unidade_combinado", precision: 10, scale: 2
    t.boolean "exemplo", default: false, null: false
    t.integer "montagem_id"
    t.string "extracao_estado"
    t.string "pdf_estado"
    t.integer "pdf_paginas"
    t.datetime "pdf_pedido_em"
    t.datetime "pdf_gerado_em"
    t.string "pdf_aviso"
    t.integer "foto_da_arte_id"
    t.index ["approved_version_id"], name: "index_arquivos_on_approved_version_id"
    t.index ["arte_id"], name: "index_arquivos_on_arte_id"
    t.index ["client_id"], name: "index_arquivos_on_client_id"
    t.index ["deleted_at"], name: "index_arquivos_on_deleted_at"
    t.index ["exemplo"], name: "index_arquivos_on_exemplo"
    t.index ["foto_da_arte_id"], name: "index_arquivos_on_foto_da_arte_id"
    t.index ["modelo_id"], name: "index_arquivos_on_modelo_id"
    t.index ["molde_id"], name: "index_arquivos_on_molde_id"
    t.index ["montagem_id"], name: "index_arquivos_on_montagem_id"
    t.index ["peca_id"], name: "index_arquivos_on_peca_id"
    t.index ["referencia_id"], name: "index_arquivos_on_referencia_id"
    t.index ["tamanho_id"], name: "index_arquivos_on_tamanho_id"
    t.index ["tipo_corte"], name: "index_arquivos_on_tipo_corte"
    t.index ["uuid"], name: "index_arquivos_on_uuid", unique: true
  end

  create_table "artes", force: :cascade do |t|
    t.string "uuid", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "tipo", default: "calcado", null: false
    t.integer "numero"
    t.boolean "no_catalogo", default: false, null: false
    t.string "familia", default: "", null: false
    t.integer "materia_prima_id"
    t.decimal "espacamento_mm", precision: 5, scale: 2
    t.boolean "girar_dtf", default: false, null: false
    t.index ["materia_prima_id"], name: "index_artes_on_materia_prima_id"
    t.index ["no_catalogo"], name: "index_artes_on_no_catalogo"
    t.index ["tipo", "familia", "numero"], name: "index_artes_on_tipo_and_familia_and_numero", unique: true
    t.index ["uuid"], name: "index_artes_on_uuid", unique: true
  end

  create_table "baixas_producao", force: :cascade do |t|
    t.string "uuid", null: false
    t.integer "pedido_id", null: false
    t.string "etapa", null: false
    t.string "nivel", null: false
    t.json "linhas", default: [], null: false
    t.decimal "medida", precision: 12, scale: 4, null: false
    t.decimal "esperado", precision: 12, scale: 4
    t.boolean "fora_da_faixa", default: false, null: false
    t.integer "user_id"
    t.string "changed_by"
    t.datetime "desfeita_em"
    t.integer "desfeita_por_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.json "contagens", default: {}, null: false
    t.integer "reposicao_id"
    t.json "medidas", default: {}, null: false
    t.integer "maquina_id"
    t.index ["desfeita_por_id"], name: "index_baixas_producao_on_desfeita_por_id"
    t.index ["maquina_id"], name: "index_baixas_producao_on_maquina_id"
    t.index ["pedido_id", "etapa"], name: "index_baixas_producao_on_pedido_id_and_etapa"
    t.index ["pedido_id"], name: "index_baixas_producao_on_pedido_id"
    t.index ["reposicao_id"], name: "index_baixas_producao_on_reposicao_id"
    t.index ["user_id"], name: "index_baixas_producao_on_user_id"
    t.index ["uuid"], name: "index_baixas_producao_on_uuid", unique: true
  end

  create_table "bans", force: :cascade do |t|
    t.string "uuid", null: false
    t.string "ip_address", null: false
    t.string "reason"
    t.datetime "expires_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["ip_address"], name: "index_bans_on_ip_address"
    t.index ["uuid"], name: "index_bans_on_uuid", unique: true
  end

  create_table "camadas_construcao", force: :cascade do |t|
    t.integer "construcao_id", null: false
    t.integer "posicao", null: false
    t.integer "materia_prima_id", null: false
    t.boolean "do_cliente", default: false, null: false
    t.string "lado"
    t.integer "ligante_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "dubla"
    t.integer "ordem_da_dublagem"
    t.index ["construcao_id", "posicao"], name: "index_camadas_construcao_on_construcao_id_and_posicao", unique: true
    t.index ["construcao_id"], name: "index_camadas_construcao_on_construcao_id"
    t.index ["ligante_id"], name: "index_camadas_construcao_on_ligante_id"
    t.index ["materia_prima_id"], name: "index_camadas_construcao_on_materia_prima_id"
  end

  create_table "clients", force: :cascade do |t|
    t.text "name", null: false
    t.text "responsible", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "deleted_at"
    t.integer "deleted_by_id"
    t.datetime "restored_at"
    t.integer "restored_by_id"
    t.string "uuid", null: false
    t.json "visibilidade", default: {}, null: false
    t.decimal "preco_metro_dtf", precision: 10, scale: 2
    t.decimal "preco_corte_dtf", precision: 10, scale: 4
    t.string "cobranca_dtf"
    t.boolean "cobrar_excedente_dtf"
    t.decimal "preco_impressao_metro_tecido", precision: 10, scale: 2
    t.string "dono_tecido"
    t.boolean "exemplo", default: false, null: false
    t.index ["deleted_at"], name: "index_clients_on_deleted_at"
    t.index ["exemplo"], name: "index_clients_on_exemplo"
    t.index ["uuid"], name: "index_clients_on_uuid", unique: true
  end

  create_table "construcoes", force: :cascade do |t|
    t.string "uuid", null: false
    t.string "nome", null: false
    t.integer "client_id"
    t.string "situacao"
    t.integer "materia_prima_id", null: false
    t.decimal "preco_final", precision: 10, scale: 2
    t.datetime "deleted_at"
    t.integer "deleted_by_id"
    t.datetime "restored_at"
    t.integer "restored_by_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "exemplo", default: false, null: false
    t.index ["client_id"], name: "index_construcoes_on_client_id"
    t.index ["deleted_at"], name: "index_construcoes_on_deleted_at"
    t.index ["exemplo"], name: "index_construcoes_on_exemplo"
    t.index ["materia_prima_id"], name: "index_construcoes_on_materia_prima_id", unique: true
    t.index ["uuid"], name: "index_construcoes_on_uuid", unique: true
  end

  create_table "cor_materiais", force: :cascade do |t|
    t.string "nome", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "uuid", null: false
    t.index ["nome"], name: "index_cor_materiais_on_nome", unique: true
    t.index ["uuid"], name: "index_cor_materiais_on_uuid", unique: true
  end

  create_table "cut_layers", force: :cascade do |t|
    t.integer "arquivo_version_id", null: false
    t.string "layer_name", null: false
    t.string "color", null: false
    t.string "annotation", default: "cut"
    t.integer "position"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.decimal "width_mm", precision: 10, scale: 2
    t.decimal "height_mm", precision: 10, scale: 2
    t.decimal "perimeter_mm", precision: 10, scale: 2
    t.decimal "area_mm2", precision: 10, scale: 2
    t.string "uuid", null: false
    t.index ["arquivo_version_id"], name: "index_cut_layers_on_arquivo_version_id"
    t.index ["uuid"], name: "index_cut_layers_on_uuid", unique: true
  end

  create_table "empresas", force: :cascade do |t|
    t.string "uuid", null: false
    t.string "nome", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "largura_papel_mm", default: 1600, null: false
    t.integer "tolerancia_abaixo_pct", default: 10, null: false
    t.integer "tolerancia_acima_pct", default: 25, null: false
    t.integer "papel_padrao_id"
    t.decimal "custo_impressao_metro", precision: 10, scale: 2
    t.decimal "custo_corte_peca", precision: 10, scale: 4
    t.json "visibilidade_cliente", default: {}, null: false
    t.integer "largura_filme_dtf_mm", default: 600, null: false
    t.integer "margem_filme_dtf_mm", default: 15, null: false
    t.decimal "espacamento_dtf_mm", precision: 5, scale: 2, default: "1.5", null: false
    t.integer "fileiras_extras_dtf", default: 0, null: false
    t.decimal "preco_metro_dtf", precision: 10, scale: 2
    t.decimal "preco_corte_dtf", precision: 10, scale: 4
    t.string "cobranca_dtf", default: "quantidade", null: false
    t.boolean "cobrar_excedente_dtf", default: true, null: false
    t.decimal "preco_impressao_metro_tecido", precision: 10, scale: 2
    t.decimal "metragem_minima_tecido", precision: 8, scale: 1
    t.integer "filme_dtf_padrao_id"
    t.decimal "preco_servico_dublagem", precision: 10, scale: 2
    t.integer "maximo_de_camadas", default: 8, null: false
    t.json "tipos_produzidos"
    t.string "tecido_de"
    t.string "assistente_passo"
    t.datetime "assistente_concluido_em"
    t.index ["filme_dtf_padrao_id"], name: "index_empresas_on_filme_dtf_padrao_id"
    t.index ["papel_padrao_id"], name: "index_empresas_on_papel_padrao_id"
    t.index ["uuid"], name: "index_empresas_on_uuid", unique: true
  end

  create_table "eventos_pedido", force: :cascade do |t|
    t.string "uuid", null: false
    t.integer "pedido_id", null: false
    t.integer "user_id"
    t.string "tipo", null: false
    t.text "recado"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["pedido_id"], name: "index_eventos_pedido_on_pedido_id"
    t.index ["user_id"], name: "index_eventos_pedido_on_user_id"
    t.index ["uuid"], name: "index_eventos_pedido_on_uuid", unique: true
  end

  create_table "excecoes_calendario", force: :cascade do |t|
    t.string "uuid", null: false
    t.date "data", null: false
    t.string "nome", null: false
    t.integer "turno_id"
    t.string "etapa"
    t.string "origem", default: "manual", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.date "data_fim", null: false
    t.json "impacto"
    t.integer "user_id"
    t.datetime "voltou_em"
    t.integer "voltou_por_id"
    t.index ["data"], name: "index_excecoes_calendario_on_data"
    t.index ["data_fim"], name: "index_excecoes_calendario_on_data_fim"
    t.index ["turno_id"], name: "index_excecoes_calendario_on_turno_id"
    t.index ["user_id"], name: "index_excecoes_calendario_on_user_id"
    t.index ["uuid"], name: "index_excecoes_calendario_on_uuid", unique: true
    t.index ["voltou_por_id"], name: "index_excecoes_calendario_on_voltou_por_id"
  end

  create_table "excecoes_calendario_maquinas", force: :cascade do |t|
    t.integer "excecao_calendario_id", null: false
    t.integer "maquina_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["excecao_calendario_id", "maquina_id"], name: "index_excecoes_maquinas_unicas", unique: true
    t.index ["excecao_calendario_id"], name: "index_excecoes_calendario_maquinas_on_excecao_calendario_id"
    t.index ["maquina_id"], name: "index_excecoes_calendario_maquinas_on_maquina_id"
  end

  create_table "exclusao_logs", force: :cascade do |t|
    t.string "registro_type", null: false
    t.integer "registro_id", null: false
    t.string "acao", null: false
    t.string "registro_rotulo", null: false
    t.string "changed_by"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "user_id"
    t.string "uuid", null: false
    t.index ["registro_type", "registro_id"], name: "index_exclusao_logs_on_registro"
    t.index ["user_id"], name: "index_exclusao_logs_on_user_id"
    t.index ["uuid"], name: "index_exclusao_logs_on_uuid", unique: true
  end

  create_table "faixas_de_preco", force: :cascade do |t|
    t.integer "molde_id", null: false
    t.string "tamanho_inicial", null: false
    t.string "tamanho_final", null: false
    t.decimal "preco_par", precision: 10, scale: 2, null: false
    t.string "uuid", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["molde_id"], name: "index_faixas_de_preco_on_molde_id"
    t.index ["uuid"], name: "index_faixas_de_preco_on_uuid", unique: true
  end

  create_table "fotos_da_fila", force: :cascade do |t|
    t.string "uuid", null: false
    t.integer "turno_id", null: false
    t.date "data", null: false
    t.datetime "inicio", null: false
    t.datetime "fim", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["inicio"], name: "index_fotos_da_fila_on_inicio"
    t.index ["turno_id", "data"], name: "index_fotos_da_fila_on_turno_id_and_data", unique: true
    t.index ["turno_id"], name: "index_fotos_da_fila_on_turno_id"
    t.index ["uuid"], name: "index_fotos_da_fila_on_uuid", unique: true
  end

  create_table "funcoes", force: :cascade do |t|
    t.string "uuid", null: false
    t.string "nome", null: false
    t.boolean "dono", default: false, null: false
    t.json "niveis", default: {}, null: false
    t.json "acoes", default: [], null: false
    t.datetime "deleted_at"
    t.integer "deleted_by_id"
    t.datetime "restored_at"
    t.integer "restored_by_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "para_cliente", default: false, null: false
    t.index ["deleted_at"], name: "index_funcoes_on_deleted_at"
    t.index ["nome"], name: "index_funcoes_on_nome", unique: true
    t.index ["uuid"], name: "index_funcoes_on_uuid", unique: true
  end

  create_table "grupo_materiais", force: :cascade do |t|
    t.string "nome", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "uuid", null: false
    t.boolean "superficie", default: true, null: false
    t.boolean "base", default: false, null: false
    t.string "estampavel", default: "sim", null: false
    t.text "ressalva"
    t.json "atributos", default: {"gramatura" => true}, null: false
    t.string "unidade", default: "m", null: false
    t.index ["nome"], name: "index_grupo_materiais_on_nome", unique: true
    t.index ["uuid"], name: "index_grupo_materiais_on_uuid", unique: true
  end

  create_table "item_pedido_pecas", force: :cascade do |t|
    t.integer "item_pedido_id", null: false
    t.integer "arquivo_id"
    t.integer "peca_id"
    t.boolean "incluida", default: true, null: false
    t.integer "position", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "uuid", null: false
    t.index ["arquivo_id"], name: "index_item_pedido_pecas_on_arquivo_id"
    t.index ["item_pedido_id", "peca_id"], name: "index_item_pedido_pecas_on_item_pedido_id_and_peca_id", unique: true
    t.index ["item_pedido_id"], name: "index_item_pedido_pecas_on_item_pedido_id"
    t.index ["peca_id"], name: "index_item_pedido_pecas_on_peca_id"
    t.index ["uuid"], name: "index_item_pedido_pecas_on_uuid", unique: true
  end

  create_table "itens_pedido", force: :cascade do |t|
    t.string "uuid", null: false
    t.integer "pedido_id", null: false
    t.integer "arquivo_id", null: false
    t.integer "materia_prima_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "arte_id"
    t.decimal "metros", precision: 8, scale: 1
    t.integer "largura_mm"
    t.decimal "preco_impressao_metro", precision: 10, scale: 2
    t.decimal "preco_impressao_metro_partida", precision: 10, scale: 2
    t.decimal "preco_tecido_metro", precision: 10, scale: 2
    t.decimal "preco_tecido_metro_partida", precision: 10, scale: 2
    t.integer "minimo_aprovado_por_id"
    t.datetime "minimo_aprovado_em"
    t.decimal "minimo_aprovado_metros", precision: 8, scale: 1
    t.string "dono_tecido"
    t.integer "construcao_id"
    t.index ["arquivo_id"], name: "index_itens_pedido_on_arquivo_id"
    t.index ["arte_id"], name: "index_itens_pedido_on_arte_id"
    t.index ["construcao_id"], name: "index_itens_pedido_on_construcao_id"
    t.index ["materia_prima_id"], name: "index_itens_pedido_on_materia_prima_id"
    t.index ["minimo_aprovado_por_id"], name: "index_itens_pedido_on_minimo_aprovado_por_id"
    t.index ["pedido_id"], name: "index_itens_pedido_on_pedido_id"
    t.index ["uuid"], name: "index_itens_pedido_on_uuid", unique: true
  end

  create_table "itens_pedido_grade", force: :cascade do |t|
    t.integer "item_pedido_id", null: false
    t.string "tamanho_nome", null: false
    t.integer "quantidade", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.decimal "preco_par", precision: 10, scale: 2
    t.integer "fileiras_extras"
    t.json "encaixe_dtf"
    t.decimal "preco_unidade", precision: 10, scale: 2
    t.decimal "preco_unidade_partida", precision: 10, scale: 2
    t.index ["item_pedido_id", "tamanho_nome"], name: "idx_grade_on_item_and_tamanho", unique: true
    t.index ["item_pedido_id"], name: "index_itens_pedido_grade_on_item_pedido_id"
  end

  create_table "itens_reposicao", force: :cascade do |t|
    t.string "uuid", null: false
    t.integer "pedido_id", null: false
    t.integer "item_origem_id", null: false
    t.integer "arquivo_id", null: false
    t.integer "peca_id"
    t.integer "tamanho_id"
    t.integer "materia_prima_id"
    t.string "lado"
    t.boolean "corta", default: true, null: false
    t.boolean "refazer_impressao", default: true, null: false
    t.boolean "refazer_corte", default: true, null: false
    t.integer "pecas", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["arquivo_id"], name: "index_itens_reposicao_on_arquivo_id"
    t.index ["item_origem_id"], name: "index_itens_reposicao_on_item_origem_id"
    t.index ["materia_prima_id"], name: "index_itens_reposicao_on_materia_prima_id"
    t.index ["peca_id"], name: "index_itens_reposicao_on_peca_id"
    t.index ["pedido_id"], name: "index_itens_reposicao_on_pedido_id"
    t.index ["tamanho_id"], name: "index_itens_reposicao_on_tamanho_id"
    t.index ["uuid"], name: "index_itens_reposicao_on_uuid", unique: true
  end

  create_table "ligacoes_dublagem", force: :cascade do |t|
    t.string "uuid", null: false
    t.integer "grupo_a_id", null: false
    t.integer "grupo_b_id", null: false
    t.string "lado"
    t.string "dubla", null: false
    t.json "a_confirmar", default: [], null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "deleted_at"
    t.integer "deleted_by_id"
    t.datetime "restored_at"
    t.integer "restored_by_id"
    t.index ["deleted_at"], name: "index_ligacoes_dublagem_on_deleted_at"
    t.index ["grupo_a_id"], name: "index_ligacoes_dublagem_on_grupo_a_id"
    t.index ["grupo_b_id"], name: "index_ligacoes_dublagem_on_grupo_b_id"
    t.index ["uuid"], name: "index_ligacoes_dublagem_on_uuid", unique: true
  end

  create_table "ligantes_da_ligacao", force: :cascade do |t|
    t.integer "ligacao_dublagem_id", null: false
    t.integer "situacao_dublagem_id"
    t.integer "grupo_material_id", null: false
    t.json "micras"
    t.integer "micras_minimo"
    t.integer "posicao", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["grupo_material_id"], name: "index_ligantes_da_ligacao_on_grupo_material_id"
    t.index ["ligacao_dublagem_id"], name: "index_ligantes_da_ligacao_on_ligacao_dublagem_id"
    t.index ["situacao_dublagem_id"], name: "index_ligantes_da_ligacao_on_situacao_dublagem_id"
  end

  create_table "maquinas", force: :cascade do |t|
    t.string "uuid", null: false
    t.string "nome", null: false
    t.datetime "deleted_at"
    t.integer "deleted_by_id"
    t.datetime "restored_at"
    t.integer "restored_by_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["uuid"], name: "index_maquinas_on_uuid", unique: true
  end

  create_table "materia_primas", force: :cascade do |t|
    t.integer "grupo_material_id", null: false
    t.integer "cor_material_id", null: false
    t.string "largura", null: false
    t.string "gramatura", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "uuid", null: false
    t.string "tipo", default: "tecido", null: false
    t.decimal "preco_metro", precision: 10, scale: 2
    t.string "densidade"
    t.decimal "espessura_mm", precision: 6, scale: 2
    t.integer "micras"
    t.string "fornecedor"
    t.decimal "consumo_g_m2", precision: 8, scale: 2
    t.index ["cor_material_id"], name: "index_materia_primas_on_cor_material_id"
    t.index ["grupo_material_id", "cor_material_id", "largura", "gramatura", "densidade", "espessura_mm", "micras", "consumo_g_m2", "fornecedor"], name: "idx_materia_primas_composite", unique: true, where: "tipo <> 'dublado'"
    t.index ["grupo_material_id"], name: "index_materia_primas_on_grupo_material_id"
    t.index ["uuid"], name: "index_materia_primas_on_uuid", unique: true
  end

  create_table "modelos", force: :cascade do |t|
    t.string "nome", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "deleted_at"
    t.integer "deleted_by_id"
    t.datetime "restored_at"
    t.integer "restored_by_id"
    t.string "uuid", null: false
    t.integer "produto_id"
    t.string "abreviacao"
    t.index ["abreviacao"], name: "index_modelos_on_abreviacao", unique: true
    t.index ["deleted_at"], name: "index_modelos_on_deleted_at"
    t.index ["nome"], name: "index_modelos_on_nome", unique: true
    t.index ["produto_id"], name: "index_modelos_on_produto_id"
    t.index ["uuid"], name: "index_modelos_on_uuid", unique: true
  end

  create_table "molde_pecas", force: :cascade do |t|
    t.integer "molde_id", null: false
    t.integer "peca_id", null: false
    t.boolean "needs_cut", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "uuid", null: false
    t.integer "pecas_por_par", default: 2, null: false
    t.boolean "espelhada", default: false, null: false
    t.index ["molde_id", "peca_id"], name: "index_molde_pecas_on_molde_id_and_peca_id", unique: true
    t.index ["molde_id"], name: "index_molde_pecas_on_molde_id"
    t.index ["peca_id"], name: "index_molde_pecas_on_peca_id"
    t.index ["uuid"], name: "index_molde_pecas_on_uuid", unique: true
  end

  create_table "moldes", force: :cascade do |t|
    t.string "nome", null: false
    t.integer "client_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "modelo_id"
    t.datetime "deleted_at"
    t.integer "deleted_by_id"
    t.datetime "restored_at"
    t.integer "restored_by_id"
    t.string "uuid", null: false
    t.string "tamanho_inicial"
    t.string "tamanho_final"
    t.integer "numero", null: false
    t.string "sufixo"
    t.integer "variacao_de_id"
    t.integer "version", default: 1, null: false
    t.integer "base_id"
    t.datetime "published_at"
    t.string "dono_tecido"
    t.boolean "exemplo", default: false, null: false
    t.index ["base_id"], name: "index_moldes_on_base_id"
    t.index ["client_id", "numero"], name: "index_moldes_on_client_id_and_numero", unique: true
    t.index ["client_id"], name: "index_moldes_on_client_id"
    t.index ["deleted_at"], name: "index_moldes_on_deleted_at"
    t.index ["exemplo"], name: "index_moldes_on_exemplo"
    t.index ["modelo_id"], name: "index_moldes_on_modelo_id"
    t.index ["uuid"], name: "index_moldes_on_uuid", unique: true
    t.index ["variacao_de_id"], name: "index_moldes_on_variacao_de_id"
  end

  create_table "movimento_estoques", force: :cascade do |t|
    t.integer "materia_prima_id", null: false
    t.integer "client_id"
    t.string "tipo", null: false
    t.decimal "quantidade", default: "0.0", null: false
    t.decimal "valor", precision: 10, scale: 2
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "uuid", null: false
    t.integer "pedido_id"
    t.integer "baixa_producao_id"
    t.integer "ordem_dublagem_id"
    t.integer "lancada_na_baixa_id"
    t.integer "lancada_na_entrega_id"
    t.integer "lancado_por_id"
    t.integer "autorizado_por_id"
    t.index ["autorizado_por_id"], name: "index_movimento_estoques_on_autorizado_por_id"
    t.index ["baixa_producao_id"], name: "index_movimento_estoques_on_baixa_producao_id"
    t.index ["client_id"], name: "index_movimento_estoques_on_client_id"
    t.index ["created_at"], name: "index_movimento_estoques_on_created_at"
    t.index ["lancada_na_baixa_id"], name: "index_movimento_estoques_on_lancada_na_baixa_id"
    t.index ["lancada_na_entrega_id"], name: "index_movimento_estoques_on_lancada_na_entrega_id"
    t.index ["lancado_por_id"], name: "index_movimento_estoques_on_lancado_por_id"
    t.index ["materia_prima_id"], name: "index_movimento_estoques_on_materia_prima_id"
    t.index ["ordem_dublagem_id"], name: "index_movimento_estoques_on_ordem_dublagem_id"
    t.index ["pedido_id"], name: "index_movimento_estoques_on_pedido_id"
    t.index ["uuid"], name: "index_movimento_estoques_on_uuid", unique: true
  end

  create_table "movimentos_da_fila", force: :cascade do |t|
    t.string "uuid", null: false
    t.integer "pedido_id", null: false
    t.integer "user_id", null: false
    t.string "etapa", null: false
    t.string "setor", null: false
    t.integer "de"
    t.integer "para"
    t.datetime "ordem_em"
    t.text "motivo"
    t.json "empurrados", default: [], null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "de_maquina_id"
    t.integer "para_maquina_id"
    t.integer "baixa_producao_id"
    t.index ["baixa_producao_id"], name: "index_movimentos_da_fila_on_baixa_producao_id"
    t.index ["de_maquina_id"], name: "index_movimentos_da_fila_on_de_maquina_id"
    t.index ["para_maquina_id"], name: "index_movimentos_da_fila_on_para_maquina_id"
    t.index ["pedido_id", "etapa", "id"], name: "index_movimentos_da_fila_on_pedido_id_and_etapa_and_id"
    t.index ["pedido_id"], name: "index_movimentos_da_fila_on_pedido_id"
    t.index ["user_id"], name: "index_movimentos_da_fila_on_user_id"
    t.index ["uuid"], name: "index_movimentos_da_fila_on_uuid", unique: true
  end

  create_table "ordens_dublagem", force: :cascade do |t|
    t.string "uuid", null: false
    t.integer "construcao_id", null: false
    t.integer "client_id"
    t.string "status", default: "gerada", null: false
    t.decimal "metros", null: false
    t.decimal "metros_feitos"
    t.integer "gerada_por_id"
    t.integer "feita_por_id"
    t.datetime "feita_em"
    t.integer "cancelada_por_id"
    t.datetime "cancelada_em"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["cancelada_por_id"], name: "index_ordens_dublagem_on_cancelada_por_id"
    t.index ["client_id"], name: "index_ordens_dublagem_on_client_id"
    t.index ["construcao_id"], name: "index_ordens_dublagem_on_construcao_id"
    t.index ["feita_por_id"], name: "index_ordens_dublagem_on_feita_por_id"
    t.index ["gerada_por_id"], name: "index_ordens_dublagem_on_gerada_por_id"
    t.index ["status"], name: "index_ordens_dublagem_on_status"
    t.index ["uuid"], name: "index_ordens_dublagem_on_uuid", unique: true
  end

  create_table "pecas", force: :cascade do |t|
    t.string "nome", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "deleted_at"
    t.integer "deleted_by_id"
    t.datetime "restored_at"
    t.integer "restored_by_id"
    t.string "uuid", null: false
    t.index ["deleted_at"], name: "index_pecas_on_deleted_at"
    t.index ["nome"], name: "index_pecas_on_nome", unique: true
    t.index ["uuid"], name: "index_pecas_on_uuid", unique: true
  end

  create_table "pedidos", force: :cascade do |t|
    t.string "uuid", null: false
    t.integer "client_id"
    t.string "status", default: "rascunho", null: false
    t.text "observacoes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "deleted_at"
    t.integer "deleted_by_id"
    t.datetime "restored_at"
    t.integer "restored_by_id"
    t.string "tipo", default: "calcado", null: false
    t.boolean "grade_antiga", default: false, null: false
    t.datetime "entregue_em"
    t.integer "entregue_por_id"
    t.integer "reposicao_de_id"
    t.string "entrega", default: "rolo", null: false
    t.integer "fileiras_extras", default: 0, null: false
    t.string "cobranca_dtf"
    t.boolean "cobrar_excedente"
    t.decimal "preco_metro", precision: 10, scale: 2
    t.decimal "preco_metro_partida", precision: 10, scale: 2
    t.decimal "preco_corte", precision: 10, scale: 4
    t.decimal "preco_corte_partida", precision: 10, scale: 4
    t.string "dono_tecido"
    t.integer "material_impressao_id"
    t.datetime "confirmado_em"
    t.integer "confirmado_por_id"
    t.date "prazo_entrega"
    t.boolean "exemplo", default: false, null: false
    t.index ["client_id"], name: "index_pedidos_on_client_id"
    t.index ["confirmado_por_id"], name: "index_pedidos_on_confirmado_por_id"
    t.index ["deleted_at"], name: "index_pedidos_on_deleted_at"
    t.index ["entregue_por_id"], name: "index_pedidos_on_entregue_por_id"
    t.index ["exemplo"], name: "index_pedidos_on_exemplo"
    t.index ["material_impressao_id"], name: "index_pedidos_on_material_impressao_id"
    t.index ["reposicao_de_id"], name: "index_pedidos_on_reposicao_de_id"
    t.index ["status"], name: "index_pedidos_on_status"
    t.index ["uuid"], name: "index_pedidos_on_uuid", unique: true
  end

  create_table "planos_da_etapa", force: :cascade do |t|
    t.integer "pedido_id", null: false
    t.string "etapa", null: false
    t.string "setor", null: false
    t.datetime "fim"
    t.json "trechos", default: [], null: false
    t.string "turno_nome", null: false
    t.date "data", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["pedido_id", "etapa"], name: "index_planos_da_etapa_on_pedido_id_and_etapa", unique: true
    t.index ["pedido_id"], name: "index_planos_da_etapa_on_pedido_id"
  end

  create_table "produtos", force: :cascade do |t|
    t.string "uuid", null: false
    t.string "nome", null: false
    t.json "grade", default: [], null: false
    t.datetime "deleted_at"
    t.integer "deleted_by_id"
    t.datetime "restored_at"
    t.integer "restored_by_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["deleted_at"], name: "index_produtos_on_deleted_at"
    t.index ["nome"], name: "index_produtos_on_nome", unique: true
    t.index ["uuid"], name: "index_produtos_on_uuid", unique: true
  end

  create_table "recortes_da_montagem", force: :cascade do |t|
    t.string "uuid", null: false
    t.integer "arquivo_id", null: false
    t.float "x", null: false
    t.float "y", null: false
    t.float "largura", null: false
    t.float "altura", null: false
    t.string "estado", default: "gerando", null: false
    t.datetime "pedido_em"
    t.integer "foto_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["arquivo_id"], name: "index_recortes_da_montagem_on_arquivo_id"
    t.index ["foto_id"], name: "index_recortes_da_montagem_on_foto_id"
    t.index ["uuid"], name: "index_recortes_da_montagem_on_uuid", unique: true
  end

  create_table "referencias", force: :cascade do |t|
    t.string "uuid", null: false
    t.integer "molde_id", null: false
    t.string "nome", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["molde_id"], name: "index_referencias_on_molde_id"
    t.index ["uuid"], name: "index_referencias_on_uuid", unique: true
  end

  create_table "responsaveis_de_pendencia", force: :cascade do |t|
    t.string "uuid", null: false
    t.string "area", null: false
    t.integer "funcao_id"
    t.integer "user_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["area"], name: "index_responsaveis_de_pendencia_on_area", unique: true
    t.index ["funcao_id"], name: "index_responsaveis_de_pendencia_on_funcao_id"
    t.index ["user_id"], name: "index_responsaveis_de_pendencia_on_user_id"
    t.index ["uuid"], name: "index_responsaveis_de_pendencia_on_uuid", unique: true
  end

  create_table "ritmos_producao", force: :cascade do |t|
    t.string "uuid", null: false
    t.string "tipo", null: false
    t.string "etapa", null: false
    t.decimal "por_hora", precision: 10, scale: 3
    t.boolean "fixar_informado", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.decimal "velocidade_mm_s", precision: 10, scale: 3
    t.decimal "pinca_s", precision: 10, scale: 3
    t.decimal "preparo_min", precision: 10, scale: 3
    t.decimal "recolhimento_pecas_min", precision: 10, scale: 3
    t.decimal "troca_min", precision: 10, scale: 3
    t.index ["tipo", "etapa"], name: "index_ritmos_producao_on_tipo_and_etapa", unique: true
    t.index ["uuid"], name: "index_ritmos_producao_on_uuid", unique: true
  end

  create_table "sequencias", force: :cascade do |t|
    t.string "nome", null: false
    t.integer "ultimo", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["nome"], name: "index_sequencias_on_nome", unique: true
  end

  create_table "sessions", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "ip_address"
    t.string "user_agent"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_sessions_on_user_id"
  end

  create_table "situacoes_dublagem", force: :cascade do |t|
    t.string "uuid", null: false
    t.string "chave", null: false
    t.string "nome", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["chave"], name: "index_situacoes_dublagem_on_chave", unique: true
    t.index ["uuid"], name: "index_situacoes_dublagem_on_uuid", unique: true
  end

  create_table "solicitacoes_aprovacao", force: :cascade do |t|
    t.string "uuid", null: false
    t.integer "arquivo_id", null: false
    t.integer "arquivo_version_id", null: false
    t.integer "user_id", null: false
    t.datetime "cancelada_em"
    t.integer "cancelada_por_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "arte_id", null: false
    t.json "arquivo_version_ids", default: [], null: false
    t.index ["arquivo_id"], name: "index_solicitacoes_aprovacao_on_arquivo_id"
    t.index ["arquivo_version_id"], name: "index_solicitacoes_aprovacao_on_arquivo_version_id"
    t.index ["arte_id"], name: "index_solicitacoes_aprovacao_on_arte_id"
    t.index ["user_id"], name: "index_solicitacoes_aprovacao_on_user_id"
    t.index ["uuid"], name: "index_solicitacoes_aprovacao_on_uuid", unique: true
  end

  create_table "tamanhos", force: :cascade do |t|
    t.integer "arquivo_id", null: false
    t.string "nome", null: false
    t.integer "position"
    t.decimal "width_mm", precision: 10, scale: 2
    t.decimal "height_mm", precision: 10, scale: 2
    t.decimal "area_mm2", precision: 10, scale: 2
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.decimal "perimeter_mm"
    t.decimal "inner_lines_mm"
    t.decimal "total_line_mm"
    t.string "preview_file"
    t.string "uuid", null: false
    t.json "numeros", default: [], null: false
    t.json "metros_por_peca", default: {}, null: false
    t.json "linhas_por_cor"
    t.index ["arquivo_id"], name: "index_tamanhos_on_arquivo_id"
    t.index ["uuid"], name: "index_tamanhos_on_uuid", unique: true
  end

  create_table "trabalhos_da_maquina", force: :cascade do |t|
    t.string "uuid", null: false
    t.integer "maquina_id", null: false
    t.string "trabalho", null: false
    t.decimal "por_hora", precision: 10, scale: 3
    t.decimal "velocidade_mm_s", precision: 10, scale: 3
    t.decimal "pinca_s", precision: 10, scale: 3
    t.decimal "preparo_min", precision: 10, scale: 3
    t.decimal "recolhimento_pecas_min", precision: 10, scale: 3
    t.decimal "troca_min", precision: 10, scale: 3
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "fixar_informado", default: false, null: false
    t.index ["maquina_id", "trabalho"], name: "index_trabalhos_da_maquina_on_maquina_id_and_trabalho", unique: true
    t.index ["maquina_id"], name: "index_trabalhos_da_maquina_on_maquina_id"
    t.index ["uuid"], name: "index_trabalhos_da_maquina_on_uuid", unique: true
  end

  create_table "turnos", force: :cascade do |t|
    t.string "uuid", null: false
    t.string "nome", null: false
    t.integer "inicio_min", null: false
    t.integer "fim_min", null: false
    t.json "dias", default: [], null: false
    t.datetime "deleted_at"
    t.integer "deleted_by_id"
    t.datetime "restored_at"
    t.integer "restored_by_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["uuid"], name: "index_turnos_on_uuid", unique: true
  end

  create_table "users", force: :cascade do |t|
    t.string "uuid", null: false
    t.string "nome", null: false
    t.string "email_address", null: false
    t.string "password_digest", null: false
    t.string "cloud_user_uuid"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "trocar_senha", default: false, null: false
    t.datetime "desativado_em"
    t.integer "desativado_por_id"
    t.boolean "mostra_exemplo", default: true, null: false
    t.boolean "boas_vindas_pendente", default: false, null: false
    t.json "tours_vistos", default: [], null: false
    t.index ["cloud_user_uuid"], name: "index_users_on_cloud_user_uuid", unique: true
    t.index ["email_address"], name: "index_users_on_email_address", unique: true
    t.index ["uuid"], name: "index_users_on_uuid", unique: true
  end

  create_table "vezes_da_foto", force: :cascade do |t|
    t.integer "foto_da_fila_id", null: false
    t.integer "pedido_id", null: false
    t.string "etapa", null: false
    t.string "setor", null: false
    t.integer "posicao"
    t.datetime "fim"
    t.datetime "previsao"
    t.json "trechos", default: [], null: false
    t.index ["foto_da_fila_id"], name: "index_vezes_da_foto_on_foto_da_fila_id"
    t.index ["pedido_id", "etapa"], name: "index_vezes_da_foto_on_pedido_id_and_etapa"
    t.index ["pedido_id"], name: "index_vezes_da_foto_on_pedido_id"
  end

  create_table "vinculos", force: :cascade do |t|
    t.string "uuid", null: false
    t.integer "user_id", null: false
    t.integer "empresa_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "funcao_id"
    t.json "acessos_extras", default: {}, null: false
    t.integer "client_id"
    t.index ["client_id"], name: "index_vinculos_on_client_id"
    t.index ["empresa_id"], name: "index_vinculos_on_empresa_id"
    t.index ["funcao_id"], name: "index_vinculos_on_funcao_id"
    t.index ["user_id", "empresa_id"], name: "index_vinculos_on_user_id_and_empresa_id", unique: true
    t.index ["user_id"], name: "index_vinculos_on_user_id"
    t.index ["uuid"], name: "index_vinculos_on_uuid", unique: true
  end

  create_table "viradas_do_pedido", force: :cascade do |t|
    t.string "uuid", null: false
    t.integer "pedido_id", null: false
    t.string "turno_nome", null: false
    t.date "data", null: false
    t.datetime "turno_fim", null: false
    t.datetime "de", null: false
    t.datetime "para"
    t.boolean "passou_a_atrasar", default: false, null: false
    t.json "nao_terminaram", default: [], null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["pedido_id"], name: "index_viradas_do_pedido_on_pedido_id"
    t.index ["turno_fim"], name: "index_viradas_do_pedido_on_turno_fim"
    t.index ["uuid"], name: "index_viradas_do_pedido_on_uuid", unique: true
  end

  add_foreign_key "alteracoes_arte", "arquivo_versions"
  add_foreign_key "alteracoes_arte", "arquivos"
  add_foreign_key "alteracoes_arte", "artes"
  add_foreign_key "alteracoes_arte", "users"
  add_foreign_key "alteracoes_da_maquina", "maquinas"
  add_foreign_key "alteracoes_da_maquina", "users"
  add_foreign_key "alteracoes_da_rede", "users"
  add_foreign_key "aprovacoes_arte", "arquivo_versions"
  add_foreign_key "aprovacoes_arte", "arquivos"
  add_foreign_key "aprovacoes_arte", "artes"
  add_foreign_key "aprovacoes_arte", "users"
  add_foreign_key "arquivo_image_metadata", "arquivo_versions"
  add_foreign_key "arquivo_moldes", "arquivos"
  add_foreign_key "arquivo_moldes", "moldes"
  add_foreign_key "arquivo_time_logs", "arquivos"
  add_foreign_key "arquivo_time_logs", "users"
  add_foreign_key "arquivo_versions", "arquivos"
  add_foreign_key "arquivo_vinculo_logs", "arquivos"
  add_foreign_key "arquivo_vinculo_logs", "moldes", column: "from_molde_id"
  add_foreign_key "arquivo_vinculo_logs", "moldes", column: "to_molde_id"
  add_foreign_key "arquivo_vinculo_logs", "pecas"
  add_foreign_key "arquivo_vinculo_logs", "pedidos"
  add_foreign_key "arquivo_vinculo_logs", "users"
  add_foreign_key "arquivos", "arquivo_versions", column: "approved_version_id"
  add_foreign_key "arquivos", "arquivos", column: "montagem_id"
  add_foreign_key "arquivos", "artes"
  add_foreign_key "arquivos", "clients"
  add_foreign_key "arquivos", "modelos"
  add_foreign_key "arquivos", "moldes"
  add_foreign_key "arquivos", "pecas"
  add_foreign_key "arquivos", "referencias"
  add_foreign_key "arquivos", "tamanhos"
  add_foreign_key "artes", "materia_primas"
  add_foreign_key "baixas_producao", "maquinas"
  add_foreign_key "baixas_producao", "pedidos"
  add_foreign_key "baixas_producao", "pedidos", column: "reposicao_id"
  add_foreign_key "baixas_producao", "users"
  add_foreign_key "baixas_producao", "users", column: "desfeita_por_id"
  add_foreign_key "camadas_construcao", "construcoes"
  add_foreign_key "camadas_construcao", "materia_primas"
  add_foreign_key "camadas_construcao", "materia_primas", column: "ligante_id"
  add_foreign_key "construcoes", "clients"
  add_foreign_key "construcoes", "materia_primas"
  add_foreign_key "cut_layers", "arquivo_versions"
  add_foreign_key "empresas", "materia_primas", column: "filme_dtf_padrao_id"
  add_foreign_key "empresas", "materia_primas", column: "papel_padrao_id"
  add_foreign_key "eventos_pedido", "pedidos"
  add_foreign_key "eventos_pedido", "users"
  add_foreign_key "excecoes_calendario", "turnos"
  add_foreign_key "excecoes_calendario", "users"
  add_foreign_key "excecoes_calendario", "users", column: "voltou_por_id"
  add_foreign_key "excecoes_calendario_maquinas", "excecoes_calendario", column: "excecao_calendario_id"
  add_foreign_key "excecoes_calendario_maquinas", "maquinas"
  add_foreign_key "exclusao_logs", "users"
  add_foreign_key "faixas_de_preco", "moldes"
  add_foreign_key "fotos_da_fila", "turnos"
  add_foreign_key "item_pedido_pecas", "arquivos"
  add_foreign_key "item_pedido_pecas", "itens_pedido", column: "item_pedido_id"
  add_foreign_key "item_pedido_pecas", "pecas"
  add_foreign_key "itens_pedido", "arquivos"
  add_foreign_key "itens_pedido", "artes"
  add_foreign_key "itens_pedido", "construcoes"
  add_foreign_key "itens_pedido", "materia_primas"
  add_foreign_key "itens_pedido", "pedidos"
  add_foreign_key "itens_pedido", "users", column: "minimo_aprovado_por_id"
  add_foreign_key "itens_pedido_grade", "itens_pedido", column: "item_pedido_id"
  add_foreign_key "itens_reposicao", "arquivos"
  add_foreign_key "itens_reposicao", "itens_pedido", column: "item_origem_id"
  add_foreign_key "itens_reposicao", "materia_primas"
  add_foreign_key "itens_reposicao", "pecas"
  add_foreign_key "itens_reposicao", "pedidos"
  add_foreign_key "itens_reposicao", "tamanhos"
  add_foreign_key "ligacoes_dublagem", "grupo_materiais", column: "grupo_a_id"
  add_foreign_key "ligacoes_dublagem", "grupo_materiais", column: "grupo_b_id"
  add_foreign_key "ligantes_da_ligacao", "grupo_materiais"
  add_foreign_key "ligantes_da_ligacao", "ligacoes_dublagem", column: "ligacao_dublagem_id"
  add_foreign_key "ligantes_da_ligacao", "situacoes_dublagem", column: "situacao_dublagem_id"
  add_foreign_key "materia_primas", "cor_materiais"
  add_foreign_key "materia_primas", "grupo_materiais"
  add_foreign_key "modelos", "produtos"
  add_foreign_key "molde_pecas", "moldes"
  add_foreign_key "molde_pecas", "pecas"
  add_foreign_key "moldes", "clients"
  add_foreign_key "moldes", "modelos"
  add_foreign_key "moldes", "moldes", column: "base_id"
  add_foreign_key "moldes", "moldes", column: "variacao_de_id"
  add_foreign_key "movimento_estoques", "baixas_producao", column: "baixa_producao_id"
  add_foreign_key "movimento_estoques", "baixas_producao", column: "lancada_na_baixa_id"
  add_foreign_key "movimento_estoques", "clients"
  add_foreign_key "movimento_estoques", "materia_primas"
  add_foreign_key "movimento_estoques", "ordens_dublagem", column: "ordem_dublagem_id"
  add_foreign_key "movimento_estoques", "pedidos"
  add_foreign_key "movimento_estoques", "pedidos", column: "lancada_na_entrega_id"
  add_foreign_key "movimento_estoques", "users", column: "autorizado_por_id"
  add_foreign_key "movimento_estoques", "users", column: "lancado_por_id"
  add_foreign_key "movimentos_da_fila", "baixas_producao", column: "baixa_producao_id"
  add_foreign_key "movimentos_da_fila", "maquinas", column: "de_maquina_id"
  add_foreign_key "movimentos_da_fila", "maquinas", column: "para_maquina_id"
  add_foreign_key "movimentos_da_fila", "pedidos"
  add_foreign_key "movimentos_da_fila", "users"
  add_foreign_key "ordens_dublagem", "clients"
  add_foreign_key "ordens_dublagem", "construcoes"
  add_foreign_key "ordens_dublagem", "users", column: "cancelada_por_id"
  add_foreign_key "ordens_dublagem", "users", column: "feita_por_id"
  add_foreign_key "ordens_dublagem", "users", column: "gerada_por_id"
  add_foreign_key "pedidos", "clients"
  add_foreign_key "pedidos", "materia_primas", column: "material_impressao_id"
  add_foreign_key "pedidos", "pedidos", column: "reposicao_de_id"
  add_foreign_key "pedidos", "users", column: "confirmado_por_id"
  add_foreign_key "pedidos", "users", column: "entregue_por_id"
  add_foreign_key "planos_da_etapa", "pedidos"
  add_foreign_key "recortes_da_montagem", "arquivos"
  add_foreign_key "recortes_da_montagem", "arquivos", column: "foto_id"
  add_foreign_key "referencias", "moldes"
  add_foreign_key "responsaveis_de_pendencia", "funcoes"
  add_foreign_key "responsaveis_de_pendencia", "users"
  add_foreign_key "sessions", "users"
  add_foreign_key "solicitacoes_aprovacao", "arquivo_versions"
  add_foreign_key "solicitacoes_aprovacao", "arquivos"
  add_foreign_key "solicitacoes_aprovacao", "artes"
  add_foreign_key "solicitacoes_aprovacao", "users"
  add_foreign_key "tamanhos", "arquivos"
  add_foreign_key "trabalhos_da_maquina", "maquinas"
  add_foreign_key "vezes_da_foto", "fotos_da_fila", column: "foto_da_fila_id", on_delete: :cascade
  add_foreign_key "vezes_da_foto", "pedidos"
  add_foreign_key "vinculos", "clients"
  add_foreign_key "vinculos", "empresas"
  add_foreign_key "vinculos", "funcoes"
  add_foreign_key "vinculos", "users"
  add_foreign_key "viradas_do_pedido", "pedidos"
end
