// Etapa 2.13 (1/3): the Pendências page lists, read only, what keeps the
// unconfirmed pedidos from being confirmed, by pedido and área. A tecido draft
// made of a corrida with no client is pending at once; the page links to
// the pedido, filters by área and has a link in the menu.
const fs = require("fs");
const os = require("os");
const path = require("path");
const { BASE_URL, runSpec } = require("./support/runner");
const { uploadFileAndWait } = require("./support/upload");

runSpec("Pendências E2E Tests", async ({ page, test }) => {
  const nome = `pendencias${Date.now()}`;
  // Outside the repo: an "e2e-" prefix would be read as part of the name.
  const pasta = fs.mkdtempSync(path.join(os.tmpdir(), "pendencias-"));
  const original = path.join(pasta, `${nome}.tif`);
  const ids = {};
  fs.copyFileSync(path.join(__dirname, "..", "spec", "fixtures", "files", "01.tif"), original);

  await test("Setup: a tecido draft of a corrida with no client", async () => {
    await page.goto(`${BASE_URL}/arquivos`);
    await page.selectOption('[data-upload-target="tipo"]', "corrida");
    await uploadFileAndWait(page, original);
    await page.selectOption('[data-upload-target="tipo"]', "calcado");
    await page.locator(".stamp-card").filter({ hasText: nome }).locator(".btn-add-to-order").click();
    const modal = page.locator("dialog.add-to-order-dialog[open]");
    await modal.waitFor({ timeout: 5000 });
    await modal.locator(".add-to-order-metros").fill("5");
    const [resposta] = await Promise.all([
      page.waitForResponse((r) => r.url().includes("/pedidos/adicionar_item")),
      modal.locator('button:has-text("Adicionar")').click(),
    ]);
    const dados = await resposta.json();
    if (!dados.ok) throw new Error(`Adding the corrida failed: ${dados.error}`);
    ids.pedido = dados.pedido_uuid;
  });

  await test("The menu leads to the page, where the pedido shows its pendências with the área", async () => {
    await page.goto(`${BASE_URL}/`);
    await page.locator("a.header-nav-pendencias").click();
    await page.waitForURL(/\/pendencias$/);
    const cartao = page.locator(`.pendencias-pedido[data-pedido="${ids.pedido}"]`);
    await cartao.waitFor({ timeout: 5000 });
    const texto = await cartao.innerText();
    if (!texto.includes("Pedido sem cliente") || !texto.includes("Cliente")) throw new Error(`The pedido's pendências: ${texto.replace(/\s+/g, " ")}`);
  });

  await test("The área filter keeps only its pendências; Resolver leads to the pedido", async () => {
    await page.goto(`${BASE_URL}/pendencias`);
    await page.locator('.pedidos-filtro a[data-area="preco"]').click();
    await page.waitForURL(/area=preco/);
    const linhas = await page.locator(`.pendencias-pedido[data-pedido="${ids.pedido}"] li`).evaluateAll((lis) => lis.map((li) => li.querySelector(".pendencias-area").textContent.trim()));
    if (linhas.some((area) => area !== "Preço")) throw new Error(`The Preço filter shows ${linhas.join()}`);
    await page.locator('.pedidos-filtro a[data-area="cliente"]').click();
    await page.waitForURL(/area=cliente/);
    await page.locator(`.pendencias-pedido[data-pedido="${ids.pedido}"] li a`).first().click();
    await page.waitForURL(new RegExp(`/pedidos/${ids.pedido}`));
  });

  fs.rmSync(pasta, { recursive: true, force: true });
});
