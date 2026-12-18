require "rails_helper"

# Primeiros passos 5/6a (Q6, decided 20/11/2026; 03/12/2026: only the screen and
# the shortcuts now, the play with balloons is 5/6b; the team sees it too):
# the welcome screen shows once — the dono after the wizard, the others at
# their first sign-in — with shortcuts by what the person may do.
RSpec.describe "Boas-vindas", type: :request do
  def html = Nokogiri::HTML(response.body)
  def atalhos = html.css("[data-atalho]").map { |li| li["data-atalho"] }

  before { Funcao.criar_padrao! }

  describe "a new user created by the dono" do
    let(:dono) { create(:vinculo, funcao: Funcao.dono).user }

    def cadastrar(**extra)
      CadastroDeUsuarioService.call(gestor: dono, user: User.new, dados: { nome: "Nova", email_address: "nova@x.com", funcao_uuid: create(:funcao).uuid, senha_provisoria: "provisoria-123" }, **extra)
    end

    it "is pending, and lands on the welcome screen after choosing the password" do
      expect(cadastrar.boas_vindas_pendente).to be(true)
      post session_path, params: { email_address: "nova@x.com", password: "provisoria-123" }
      patch senha_path, params: { nova_senha: "senha-nova-12345" }
      expect(response).to redirect_to(boas_vindas_url)
    end

    it "is not pending when it is a cliente final" do
      expect(cadastrar(cliente: create(:client)).boas_vindas_pendente).to be(false)
    end
  end

  describe "the screen" do
    it "lists the shortcuts the person may take and marks it seen" do
      user = entrar_com_funcao(niveis: { "pedidos" => 2, "clientes" => 2, "artes" => 2 })
      user.update!(boas_vindas_pendente: true)
      get boas_vindas_path
      expect([ response, atalhos, user.reload.boas_vindas_pendente ]).to match([ have_http_status(:ok), %w[cliente arte pedido painel], false ])
    end

    it "hides the shortcuts the person may not take" do
      entrar_com_funcao(niveis: { "pedidos" => 1 })
      get boas_vindas_path
      expect(atalhos).to eq(%w[painel])
    end

    it "offers the sample data only to the dono, and only while there is none" do
      entrar_com_funcao(niveis: { "pedidos" => 1 })
      get boas_vindas_path
      expect(html.css("[data-boas-vindas-exemplo]")).to be_empty
    end

    it "shows the dono the sample button, gone once a sample exists" do
      entrar_como(create(:vinculo, funcao: Funcao.dono).user)
      get boas_vindas_path
      expect(html.css("[data-boas-vindas-exemplo]")).not_to be_empty
      create(:client, exemplo: true)
      get boas_vindas_path
      expect(html.css("[data-boas-vindas-exemplo]")).to be_empty
    end
  end

  describe "the first access and the wizard" do
    it "makes the first dono pending", sem_login: true do
      Funcao.destroy_all
      user = ConfiguracaoInicialService.call(empresa_nome: "Fábrica X", nome: "Ana", email_address: "ana@x.com", password: "senha-segura-123")
      expect(user.boas_vindas_pendente).to be(true)
    end

    it "sends the pending dono to the welcome screen on concluding the wizard, and to the Painel when seen" do
      user = entrar_como(create(:vinculo, funcao: Funcao.dono).user)
      user.update!(boas_vindas_pendente: true)
      patch passo_do_assistente_path("materiais"), params: { assistente: {} }
      expect(response).to redirect_to(boas_vindas_path)
      user.update!(boas_vindas_pendente: false)
      patch passo_do_assistente_path("materiais"), params: { assistente: {} }
      expect(response).to redirect_to(painel_path)
    end

    it "keeps the pending dono off the welcome screen while the wizard is unfinished" do
      Empresa.atual.update!(assistente_passo: "produz")
      user = create(:vinculo, funcao: Funcao.dono).user
      user.update!(boas_vindas_pendente: true)
      post session_path, params: { email_address: user.email_address, password: "senha-segura-123" }
      expect(response).to redirect_to(painel_url)
    end
  end

  it "refuses a cliente final" do
    funcao = create(:funcao, :para_cliente, niveis: Autorizacao::NIVEL_MAXIMO_PARA_CLIENTE)
    entrar_como(create(:vinculo, user: create(:user), client: create(:client), funcao: funcao).user)
    get boas_vindas_path
    expect(response).to have_http_status(:forbidden)
  end
end
