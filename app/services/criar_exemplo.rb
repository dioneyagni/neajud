# Creates the sample data (Primeiros passos 4/6a, decided 02/12/2026): a
# client and, for each kind the factory produces (OQueProduzimos), what that
# kind needs to look alive. Only once: while any sample is active it does
# nothing. Run by CriarExemploJob (the files are processed there, never in
# the request); the 5/6 play calls it too.
#
# Usage: CriarExemplo.call(autoria: { changed_by: ip, user: user }) # => :criado | :ja_existe
class CriarExemplo
  # One builder per kind, each answering `criar!`. Kinds without one yet
  # (4/6b tecido, 4/6c calçado and dublagem) are skipped.
  CONSTRUTORES = { "dtf" => ExemploDtf, "tecido" => ExemploTecido, "calcado" => ExemploCalcado }.freeze
  NOME_DO_CLIENTE = "Cliente de exemplo".freeze

  def self.call(autoria:, amostras: AmostrasDoExemplo.new, produzimos: OQueProduzimos.atual)
    new(autoria, amostras, produzimos).call
  end

  def initialize(autoria, amostras, produzimos)
    @autoria = autoria
    @amostras = amostras
    @produzimos = produzimos
  end

  def call
    return :ja_existe if ExemploDaEmpresa.existe?

    client = Client.create!(name: nome_livre, responsible: "Equipe de exemplo", exemplo: true)
    CONSTRUTORES.each do |tipo, construtor|
      construtor.new(client: client, amostras: @amostras, autoria: @autoria).criar! if produz?(tipo)
    end
    :criado
  end

  private

  # The tecido sample serves both corrida and cor lisa.
  def produz?(tipo)
    tipo == "tecido" ? @produzimos.tecido? : @produzimos.produz?(tipo)
  end

  # Names stay unique across the trash: after erasing a sample, the next one
  # is "Cliente de exemplo 2".
  def nome_livre
    (1..).lazy.map { |n| n == 1 ? NOME_DO_CLIENTE : "#{NOME_DO_CLIENTE} #{n}" }.find { |nome| !Client.exists?(name: nome) }
  end
end
