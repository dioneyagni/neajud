// Etapa 2.13 (1/3): the Pendências page lists, read only, what keeps the
// unconfirmed pedidos from being confirmed, by pedido and área. A tecido draft
// made of a corrida with no client is pending at once; the page links to
// the pedido, filters by área and has a link in the menu. 2/3: the dono
// chooses the função that answers for an área (then a person of it), and
// "Minhas" and "Sem responsável" follow it. 3/3: the header count, the
// home's strip and the page opening on "Minhas" follow it too.
const { irPeloMenu } = require("./support/sessao");
const fs = require("fs");
const os = require("os");
const path = require("path");
const { BASE_URL, runSpec } = require("./support/runner");
const { uploadFileAndWait } = require("./support/upload");
const { modeloOficial } = require("./support/catalogo");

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
    await irPeloMenu(page, "Hoje", "Pendências");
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

  // 2.14 (3/3a): the photos of a received montagem are pending by montagem, in their own área.
  await test("An extracted montagem's photos are listed by montagem, in the Arquivo recebido área", async () => {
    const cdr = path.join(pasta, `${nome}-montagem.cdr`);
    fs.copyFileSync(path.join(__dirname, "..", "spec", "fixtures", "files", "montagem.cdr"), cdr);
    await page.goto(`${BASE_URL}/arquivos`);
    await uploadFileAndWait(page, cdr);
    await page.goto(`${BASE_URL}/pendencias?area=arquivo_recebido`);
    const foto = page.locator("section.pendencias-montagem li").filter({ hasText: `${nome}-montagem-foto-01` });
    await foto.first().waitFor({ timeout: 30000 });
    const texto = await foto.first().innerText();
    if (!texto.includes("Arquivo recebido") || !texto.includes("sem responsável")) throw new Error(`The photo's line: ${texto.replace(/\s+/g, " ")}`);
    // Absence on purpose: another área's filter hides the photos.
    await page.goto(`${BASE_URL}/pendencias?area=preco`);
    if (await page.locator("section.pendencias-montagem").count() !== 0) throw new Error("The Preço filter must not list received photos");
    await page.goto(`${BASE_URL}/pendencias?ver=sem_responsavel`);
    await page.locator("section.pendencias-montagem").first().waitFor({ timeout: 5000 });
  });

  // 2.14 (3/3b): resolving a photo (dialog, real click) makes an approved arte and the photo leaves the list.
  await test("Resolving a photo creates the approved arte and takes the photo off the list", async () => {
    const post = (url, campos) => page.evaluate(async ({ url, campos }) => {
      const token = document.querySelector('meta[name="csrf-token"]')?.content || "";
      return (await fetch(url, { method: "POST", body: new URLSearchParams({ authenticity_token: token, ...campos }) })).ok;
    }, { url, campos });
    const tenis = await modeloOficial(page, "Tenis");
    const cliente = await page.evaluate(async (n) => (await (await fetch(`/clients/search?q=${n}`)).json()).find((c) => c.name === n)?.id, `${nome}-cli`);
    if (!cliente) await post("/clients", { "client[name]": `${nome}-cli`, "client[responsible]": "T" });
    const clienteUuid = cliente || await page.evaluate(async (n) => (await (await fetch(`/clients/search?q=${n}`)).json()).find((c) => c.name === n)?.id, `${nome}-cli`);
    await post("/moldes", { "molde[sufixo]": `${nome}-molde`, "molde[client_uuid]": clienteUuid, "molde[modelo_uuid]": tenis.id,
      "molde[tamanho_inicial]": "34", "molde[tamanho_final]": "44" });

    await page.goto(`${BASE_URL}/pendencias?area=arquivo_recebido`);
    const linha = page.locator("section.pendencias-montagem li").filter({ hasText: `${nome}-montagem-foto-01` }).first();
    await linha.getByRole("button", { name: "Resolver" }).click();
    const janela = linha.locator("dialog[open]");
    await janela.waitFor({ timeout: 5000 });
    await janela.locator('select[name="molde_uuid"]').selectOption({ label: await janela.locator('select[name="molde_uuid"] option', { hasText: `${nome}-molde` }).first().innerText() });
    await janela.locator('input[name="numero"]').fill("20");
    await janela.locator('input[name="nome"]').fill("Bluey Azul");
    await janela.locator('input[name="original_file"]').setInputFiles(original);
    await Promise.all([page.waitForURL(`${BASE_URL}/pendencias`), janela.getByRole("button", { name: "Resolver" }).click()]);
    await page.getByText("Arte created:").waitFor({ timeout: 15000 });
    await page.goto(`${BASE_URL}/pendencias?area=arquivo_recebido`);
    // Absence on purpose: a resolved photo is no longer pending.
    if (await page.locator("section.pendencias-montagem li").filter({ hasText: `${nome}-montagem-foto-01` }).count() !== 0) throw new Error("The resolved photo is still listed");
  });

  // 2.14 (3/3b): "Escolher arte que já existe" — the arte made above, picked by cliente → molde → arte.
  await test("A second photo is linked to the arte that already exists, picked in the dialog", async () => {
    const cdr = path.join(pasta, `${nome}-outra.cdr`);
    fs.copyFileSync(path.join(__dirname, "..", "spec", "fixtures", "files", "montagem.cdr"), cdr);
    await page.goto(`${BASE_URL}/arquivos`);
    await uploadFileAndWait(page, cdr);
    await page.goto(`${BASE_URL}/pendencias?area=arquivo_recebido`);
    const linha = page.locator("section.pendencias-montagem li").filter({ hasText: `${nome}-outra-foto-01` }).first();
    await linha.waitFor({ timeout: 30000 });
    const foto = (await linha.getAttribute("data-foto"));
    await linha.getByRole("button", { name: "Resolver" }).click();
    const janela = linha.locator("dialog[open]");
    await janela.waitFor({ timeout: 5000 });
    await janela.locator('select[name="molde_uuid"]').selectOption({ label: await janela.locator('select[name="molde_uuid"] option', { hasText: `${nome}-molde` }).first().innerText() });
    await janela.getByRole("button", { name: "Escolher arte que já existe" }).click();
    await janela.locator(".resolver-foto-arte").first().waitFor({ timeout: 10000 });
    await janela.locator(".resolver-foto-arte").filter({ hasText: "Bluey Azul" }).locator('input[type="radio"]').check();
    await Promise.all([page.waitForURL(`${BASE_URL}/pendencias`), janela.getByRole("button", { name: "Resolver" }).click()]);
    await page.getByText("as its projeto do tênis").waitFor({ timeout: 15000 });
    await page.goto(`${BASE_URL}/pendencias?area=arquivo_recebido`);
    // Absence on purpose: a linked photo is no longer pending.
    if (await page.locator(`li[data-foto="${foto}"]`).count() !== 0) throw new Error("The linked photo is still listed");
    // 3/3c1: the gallery card of that arte says it has a projeto do tênis.
    await page.goto(`${BASE_URL}/arquivos`);
    await page.locator(".stamp-card-projeto").first().waitFor({ timeout: 10000 });
  });

  // 2.14 (3/3b3): "Dispensar" sends a leftover photo to the trash after a confirmation.
  await test("A leftover photo is dispensed after confirming and leaves the list", async () => {
    const cdr = path.join(pasta, `${nome}-sobra.cdr`);
    fs.copyFileSync(path.join(__dirname, "..", "spec", "fixtures", "files", "montagem.cdr"), cdr);
    await page.goto(`${BASE_URL}/arquivos`);
    await uploadFileAndWait(page, cdr);
    await page.goto(`${BASE_URL}/pendencias?area=arquivo_recebido`);
    const linha = page.locator("section.pendencias-montagem li").filter({ hasText: `${nome}-sobra-foto-01` }).first();
    await linha.waitFor({ timeout: 30000 });
    const foto = await linha.getAttribute("data-foto");
    // The runner accepts the confirmation by itself (support/runner.js).
    await linha.getByRole("button", { name: "Dispensar" }).click();
    await page.getByText("dispensed (in the trash)").waitFor({ timeout: 15000 });
    // Absence on purpose: a dispensed photo is in the trash, not pending.
    if (await page.locator(`li[data-foto="${foto}"]`).count() !== 0) throw new Error("The dispensed photo is still listed");
  });

  // 2.14 (3/3c2): the finished shoe's photo is sent from the arte's page and tags the gallery card.
  await test("The finished shoe's photo is sent to the arte, tags the card and can be removed", async () => {
    await page.goto(`${BASE_URL}/arquivos`);
    await page.locator(".stamp-card:has(.stamp-card-projeto) a").first().click();
    await page.locator("#tenis-pronto").waitFor({ timeout: 10000 });
    const tif = path.join(pasta, `${nome}-pronto.tif`);
    fs.copyFileSync(path.join(__dirname, "..", "spec", "fixtures", "files", "01.tif"), tif);
    await page.locator("#tenis-pronto-foto").setInputFiles(tif);
    await page.locator("#tenis-pronto").getByRole("button", { name: "Enviar foto" }).click();
    await page.locator("#tenis-pronto .tenis-pronto-foto").first().waitFor({ timeout: 15000 });
    await page.goto(`${BASE_URL}/arquivos`);
    await page.locator(".stamp-card-pronto").first().waitFor({ timeout: 10000 });
    await page.locator(".stamp-card:has(.stamp-card-pronto) a").first().click();
    await page.locator("#tenis-pronto .tenis-pronto-foto").first().waitFor({ timeout: 10000 });
    await page.locator("#tenis-pronto").getByRole("button", { name: "Remover" }).first().click();
    await page.getByText("dispensed (in the trash)").waitFor({ timeout: 15000 });
  });

  const linhaDaArea = (area) => page.locator(`.pendencias-responsaveis-linha[data-area="${area}"]`);
  // Open by itself only while nothing is set: never toggle, set it.
  const abrirResponsaveis = () => page.evaluate(() => { document.querySelector("details.pendencias-responsaveis").open = true; });
  // The page is already at /pendencias, so waiting for that URL returns at once
  // and the next goto cancels the PATCH (CI, 07/12/2026): wait for the page the
  // PATCH redirects to, with its notice.
  const salvando = async (acao) => {
    await Promise.all([
      page.waitForResponse((r) => r.request().method() === "GET" && r.url().endsWith("/pendencias") && r.request().redirectedFrom() !== null),
      acao,
    ]);
    // The response comes before the new page commits: its notice is the proof.
    await page.getByText("Responsável por Cliente salvo.").waitFor({ timeout: 10000 });
  };
  const cartaoDoPedido = () => page.locator(`.pendencias-pedido[data-pedido="${ids.pedido}"]`);

  await test("Without a responsável the pendência is sem responsável; choosing the função makes it Minhas", async () => {
    await page.goto(`${BASE_URL}/pendencias?ver=sem_responsavel`);
    await cartaoDoPedido().locator('li[data-tipo="pedido_sem_cliente"] .pendencias-responsavel--nenhum').waitFor({ timeout: 5000 });
    await page.goto(`${BASE_URL}/pendencias`);
    await abrirResponsaveis();
    await salvando(linhaDaArea("cliente").locator('select[name="funcao_uuid"]').selectOption({ label: "Dono" }));
    await page.locator(`.pendencias-responsaveis-linha[data-area="cliente"] select[name="funcao_uuid"] option:checked`).waitFor({ state: "attached" });
    await page.goto(`${BASE_URL}/pendencias?ver=minhas`);
    const texto = await cartaoDoPedido().locator('li[data-tipo="pedido_sem_cliente"]').innerText();
    if (!texto.includes("Você (Dono)")) throw new Error(`The cliente pendência isn't mine: ${texto.replace(/\s+/g, " ")}`);
  });

  // 3/3: who answers for something sees the count, the home's strip, and the page opens on Minhas.
  await test("The header count and the home's strip show the person's own; the page opens on Minhas", async () => {
    await page.goto(`${BASE_URL}/`);
    const selo = await page.locator("a.header-nav-pendencias .pendencias-selo").innerText();
    if (!(Number(selo) >= 1)) throw new Error(`The header count is "${selo}"`);
    const faixa = await page.locator(".minhas-pendencias-faixa").innerText();
    if (!faixa.includes("pendência") || !faixa.includes("Cliente")) throw new Error(`The home's strip: ${faixa.replace(/\s+/g, " ")}`);
    await page.locator(".minhas-pendencias-faixa a").click();
    await page.waitForURL(/ver=minhas/);
    await page.goto(`${BASE_URL}/pendencias`);
    await page.locator('.pedidos-filtro a[data-ver="minhas"][aria-current="page"]').waitFor({ timeout: 5000 });
    await page.locator('.pedidos-filtro a[data-ver="todas"]').click();
    await page.waitForURL(/ver=todas/);
    await page.locator('.pedidos-filtro a[data-ver="todas"][aria-current="page"]').waitFor({ timeout: 5000 });
  });

  await test("Choosing a person of the função narrows it to her; clearing the função frees it again", async () => {
    await page.goto(`${BASE_URL}/pendencias`);
    await abrirResponsaveis();
    const pessoa = linhaDaArea("cliente").locator('select[name="user_uuid"]');
    const opcoes = await pessoa.locator("option").count();
    if (opcoes < 2) throw new Error("The Dono função lists no person");
    await salvando(pessoa.selectOption({ index: 1 }));
    await page.goto(`${BASE_URL}/pendencias?ver=minhas`);
    if (!(await cartaoDoPedido().locator('li[data-tipo="pedido_sem_cliente"]').count())) throw new Error("The person it was set to doesn't see it as hers");
    await page.goto(`${BASE_URL}/pendencias`);
    await abrirResponsaveis();
    await salvando(linhaDaArea("cliente").locator('select[name="funcao_uuid"]').selectOption({ value: "" }));
    await page.goto(`${BASE_URL}/pendencias?ver=sem_responsavel`);
    await cartaoDoPedido().locator('li[data-tipo="pedido_sem_cliente"]').waitFor({ timeout: 5000 });
  });

  fs.rmSync(pasta, { recursive: true, force: true });
});
