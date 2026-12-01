require "open3"

# Thin interface over the programs the bin/ scripts call (gh, git, the
# checks), so specs hand them a fake. stdout and stderr come together.
#
#   ComandoExterno.new.rodar("git", "status").saida
class ComandoExterno
  Resultado = Struct.new(:saida, :ok)

  def rodar(*args)
    saida, status = Open3.capture2e(*args)
    Resultado.new(saida.scrub, status.success?)
  rescue Errno::ENOENT => e
    Resultado.new("could not run #{args.first.inspect}: #{e.message}", false)
  end
end
