class DxfOrganizationService
  OVERLAP_ERROR = "file has 1 or more stacked cuts"

  def self.call(arquivo)
    new(arquivo).call
  end

  def initialize(arquivo)
    @arquivo = arquivo
  end

  def call
    return unless @arquivo.extension.downcase == "dxf"

    version = @arquivo.approved_version
    return unless version

    input_path = version.original_path
    return unless File.exist?(input_path)

    detect_tamanhos(input_path)
  end

  # What bin/detect-tamanhos.js finds in the approved version's file: the
  # sizes (each with its lines by layer color, Painel 2/4a2) and overlaps;
  # nil when it finds none or fails. Also used by MedirCamadasDoCorte.
  # Usage: DxfOrganizationService.new(corte).deteccao&.dig("tamanhos", 0, "linhas_por_cor")
  def deteccao(path = @arquivo.approved_version&.original_path)
    return unless path && File.exist?(path)

    script = Rails.root.join("bin", "detect-tamanhos.js").to_s
    output = `node #{Shellwords.escape(script)} #{Shellwords.escape(path)} #{Shellwords.escape(@arquivo.filename.to_s)} 2>/dev/null`.strip
    return if output.blank?

    result = JSON.parse(output)
    result if result["tamanhos"].is_a?(Array) && result["tamanhos"].any?
  rescue JSON::ParserError
    nil
  end

  private

  def detect_tamanhos(path)
    result = deteccao(path)
    return unless result

    tamanho_records = substituir_tamanhos(result["tamanhos"])
    tamanho_records.each { |record| generate_tamanho_preview(record, path) }

    overlaps = result["overlaps"] || []
    if overlaps.any?
      hole_colors = cut_layer_hole_colors
      colors_to_remove = overlaps
        .flat_map { |o| [ o["color_a"], o["color_b"] ] }
        .uniq
        .select { |c| hole_colors.include?(c) }

      if colors_to_remove.any?
        remove_tamanhos_by_color(colors_to_remove, tamanho_records, result["tamanhos"])
      end

      unresolved = overlaps.reject { |o|
        colors_to_remove.include?(o["color_a"]) || colors_to_remove.include?(o["color_b"])
      }

      if unresolved.any?
        @arquivo.update!(organize_error: OVERLAP_ERROR)
      else
        @arquivo.update!(organize_error: nil)
      end
    else
      @arquivo.update!(organize_error: nil)
    end
  end

  # One transaction: two jobs for the same corte (two quick saves) used to
  # interleave their destroy_all/create and leave both sets (5 sizes became 8,
  # 14/12/2026). SQLite serializes the writers, so the last replacement wins whole.
  def substituir_tamanhos(detectados)
    Tamanho.transaction do
      @arquivo.tamanhos.destroy_all
      detectados.map do |t|
        @arquivo.tamanhos.create!(
          nome: t["nome"], position: t["position"], width_mm: t["width_mm"], height_mm: t["height_mm"],
          area_mm2: t["area_mm2"], perimeter_mm: t["perimeter_mm"], inner_lines_mm: t["inner_lines_mm"],
          total_line_mm: t["total_line_mm"], linhas_por_cor: t["linhas_por_cor"]
        )
      end
    end
  end

  def cut_layer_hole_colors
    version = @arquivo.approved_version
    return [] unless version

    version.cut_layers.where(annotation: "hole").pluck(:color)
  end

  def remove_tamanhos_by_color(colors, records, raw_data)
    raw_data.each_with_index do |raw, idx|
      next unless colors.include?(raw["color"])

      records[idx]&.destroy!
    end
  end

  def generate_tamanho_preview(tamanho, dxf_path)
    version = @arquivo.approved_version
    return unless version

    preview_dir = File.join(version.storage_dir, "tamanho_previews")
    png_path = File.join(preview_dir, "#{tamanho.position}.png")

    if File.exist?(png_path)
      tamanho.update_column(:preview_file, png_path)
      return
    end

    FileUtils.mkdir_p(preview_dir)

    extracted_dxf = tamanho.dxf_extraido_path(version)
    svg_path = File.join(preview_dir, "#{tamanho.position}.svg")

    extract_script = Rails.root.join("bin", "extract-tamanho-dxf.js").to_s
    preview_script = Rails.root.join("bin", "generate-dxf-preview.js").to_s

    extract_output = `node #{Shellwords.escape(extract_script)} #{Shellwords.escape(dxf_path)} #{Shellwords.escape(extracted_dxf)} #{Shellwords.escape(tamanho.position.to_s)} 2>/dev/null`
    return unless $?.success? && File.exist?(extracted_dxf)

    svg_output = `node #{Shellwords.escape(preview_script)} #{Shellwords.escape(extracted_dxf)} #{Shellwords.escape(svg_path)} 2>/dev/null`
    return unless $?.success? && File.exist?(svg_path)

    system("convert", svg_path, "-resize", "150x>", "-define", "png:color-type=6", png_path)
    return unless $?.success? && File.exist?(png_path)

    tamanho.update_column(:preview_file, png_path)
  end

  def self.generate_tamanho_previews(arquivo)
    service = new(arquivo)
    version = arquivo.approved_version
    return unless version

    dxf_path = version.original_path
    return unless File.exist?(dxf_path)

    arquivo.tamanhos.each { |t| service.send(:generate_tamanho_preview, t, dxf_path) }
  end
end
