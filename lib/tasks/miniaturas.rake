namespace :miniaturas do
  desc "Gera a miniatura (WebP 400 px) das prévias PNG que ainda não têm. Escreve em storage/: rodar com o Dione sabendo (em dev, faça bin/dev-backup antes)."
  task gerar: :environment do
    feitas = 0
    ArquivoVersion.where.not(preview_file: [ nil, "" ]).find_each do |versao|
      next if MiniaturaDaPrevia.existente(versao.preview_file)

      feitas += 1 if MiniaturaDaPrevia.gerar(versao.preview_file)
    end
    puts "#{feitas} miniatura(s) gerada(s)"
  end
end
