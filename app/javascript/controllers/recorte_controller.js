import { Controller } from "@hotwired/stimulus"

// "Marcar áreas da montagem" (Etapa 2.14, montagem vetorial): drag rectangles over
// the preview of the montagem's PDF. Each area is kept as a proportion of the
// image (0..1, origin top-left), never screen pixels, and goes to the server as
// JSON in the hidden field. The preview has the page's aspect, so the proportion
// of the image is the proportion of the PDF page.
const MINIMO = 0.01

export default class extends Controller {
  static targets = ["quadro", "imagem", "lista", "contagem", "vazio", "campo", "enviar"]

  connect() {
    this.areas = []
    this.atual = null
  }

  comecar(event) {
    if (event.button !== 0) return
    const ponto = this.ponto(event)
    this.atual = { origem: ponto, caixa: this.caixaVisual() }
    this.atual.caixa.dataset.rascunho = "true"
    this.quadroTarget.setPointerCapture(event.pointerId)
  }

  arrastar(event) {
    if (!this.atual) return
    this.desenhar(this.atual.caixa, this.retangulo(this.atual.origem, this.ponto(event)))
  }

  terminar(event) {
    if (!this.atual) return
    const area = this.retangulo(this.atual.origem, this.ponto(event))
    const caixa = this.atual.caixa
    this.atual = null
    if (area.largura < MINIMO || area.altura < MINIMO) return caixa.remove()
    delete caixa.dataset.rascunho
    this.areas.push({ ...area, caixa })
    this.rotular(caixa, this.areas.length)
    this.atualizar()
  }

  remover(event) {
    const indice = Number(event.currentTarget.dataset.indice)
    this.areas[indice].caixa.remove()
    this.areas.splice(indice, 1)
    this.areas.forEach((a, i) => this.rotular(a.caixa, i + 1))
    this.atualizar()
  }

  ponto(event) {
    const r = this.imagemTarget.getBoundingClientRect()
    const limitar = v => Math.min(1, Math.max(0, v))
    return { x: limitar((event.clientX - r.left) / r.width), y: limitar((event.clientY - r.top) / r.height) }
  }

  retangulo(a, b) {
    return { x: Math.min(a.x, b.x), y: Math.min(a.y, b.y), largura: Math.abs(a.x - b.x), altura: Math.abs(a.y - b.y) }
  }

  caixaVisual() {
    const caixa = document.createElement("div")
    caixa.className = "recortes-area"
    this.quadroTarget.appendChild(caixa)
    return caixa
  }

  desenhar(caixa, a) {
    Object.assign(caixa.style, { left: `${a.x * 100}%`, top: `${a.y * 100}%`, width: `${a.largura * 100}%`, height: `${a.altura * 100}%` })
  }

  rotular(caixa, numero) {
    caixa.textContent = `Área ${numero}`
  }

  atualizar() {
    this.areas.forEach(a => this.desenhar(a.caixa, a))
    this.contagemTarget.textContent = this.areas.length
    this.vazioTarget.hidden = this.areas.length > 0
    this.enviarTarget.disabled = this.areas.length === 0
    this.enviarTarget.textContent = this.areas.length === 1 ? "Gerar 1 foto" : `Gerar ${this.areas.length} fotos`
    this.campoTarget.value = JSON.stringify(this.areas.map(({ x, y, largura, altura }) => ({ x, y, largura, altura })))
    this.listarAreas()
  }

  listarAreas() {
    this.listaTarget.replaceChildren(...this.areas.map((a, i) => {
      const item = document.createElement("li")
      item.append(`Área ${i + 1} · ${Math.round(a.largura * 100)}% × ${Math.round(a.altura * 100)}% do desenho `)
      const botao = document.createElement("button")
      Object.assign(botao, { type: "button", textContent: "Remover área", className: "btn btn-secondary btn-sm" })
      botao.dataset.indice = i
      botao.dataset.action = "recorte#remover"
      item.append(botao)
      return item
    }))
  }
}
