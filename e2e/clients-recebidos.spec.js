const path = require("path");
const fs = require("fs");
const os = require("os");
const { uploadFileAndWait } = require("./support/upload");
const { BASE_URL, runSpec } = require("./support/runner");

// Etapa 2.14 (1/3): the montagem a cliente sent (.cdr/.ai) is kept on his page
// as a complemento — never an arte; the gallery still lists it (nothing sent
// there is lost) but the client's arquivos count doesn't take it.
runSpec("Client page: arquivos recebidos", async ({ page, test }) => {
  const UNIQ = `RC${Date.now()}`;
  const nomes = { cliente: `Recebidos Client ${UNIQ}`, montagem: `e2e-montagem-${UNIQ}`, cdr: `e2e-cdr-${UNIQ}`, galeria: `e2e-galeria-${UNIQ}`, vetorial: `e2e-vetorial-${UNIQ}` };
  const pasta = fs.mkdtempSync(path.join(os.tmpdir(), "neajud-recebidos-"));
  let clienteUuid;

  async function enviar(arquivo) {
    await page.setInputFiles('#form-recebido input[type="file"]', arquivo);
    await page.click('#form-recebido button[type="submit"]');
  }

  await test("Setup: a client", async () => {
    await page.goto(`${BASE_URL}/clients`);
    const ok = await page.evaluate(async (nome) => {
      const token = document.querySelector('meta[name="csrf-token"]')?.content || "";
      return (await fetch("/clients", { method: "POST", body: new URLSearchParams({ authenticity_token: token, "client[name]": nome, "client[responsible]": "E2E" }) })).ok;
    }, nomes.cliente);
    if (!ok) throw new Error(`Couldn't create the client ${nomes.cliente}`);
    clienteUuid = await page.evaluate(async (nome) => (await (await fetch(`/clients/search?q=${encodeURIComponent(nome)}`)).json()).find((c) => c.name === nome)?.id, nomes.cliente);
    if (!clienteUuid) throw new Error(`Client ${nomes.cliente} not found by search`);
  });

  await test("A .ai sent from the client's page shows under Arquivos recebidos", async () => {
    const ai = path.join(pasta, `${nomes.montagem}.ai`);
    fs.writeFileSync(ai, "%PDF-1.3\n%%EOF\n");
    await page.goto(`${BASE_URL}/clients/${clienteUuid}`);
    await enviar(ai);
    await page.locator("#arquivos-recebidos .stamp-card").filter({ hasText: nomes.montagem }).waitFor({ timeout: 10000 });
  });

  await test("A .cdr is extracted: its page shows the photo, which stays out of the client's list", async () => {
    const cdr = path.join(pasta, `${nomes.cdr}.cdr`);
    fs.copyFileSync(path.join(__dirname, "..", "spec", "fixtures", "files", "montagem.cdr"), cdr);
    await page.goto(`${BASE_URL}/clients/${clienteUuid}`);
    await enviar(cdr);
    const card = page.locator("#arquivos-recebidos .stamp-card").filter({ hasText: nomes.cdr });
    await card.waitFor({ timeout: 10000 });
    await card.locator("a").first().click();
    await page.locator("#fotos-da-montagem .stamp-card").filter({ hasText: `${nomes.cdr}-foto-01` }).waitFor({ timeout: 30000 });
    // Residues of the montagem's effects can be trashed from this page.
    const foto = page.locator("#fotos-da-montagem .foto-da-montagem").filter({ hasText: `${nomes.cdr}-foto-01` });
    await foto.locator(".foto-excluir").click();
    await foto.waitFor({ state: "detached", timeout: 10000 });
    // Absence on purpose: the trashed photo is no longer listed.
    if (await page.locator("#fotos-da-montagem .stamp-card").filter({ hasText: `${nomes.cdr}-foto-01` }).count() !== 0) throw new Error("A trashed photo must leave the montagem's page");
    await page.goto(`${BASE_URL}/clients/${clienteUuid}`);
    // Absence on purpose: the photos are listed on the montagem's page, not here.
    if (await page.locator("#arquivos-recebidos .stamp-card").filter({ hasText: "-foto-01" }).count() !== 0) throw new Error("A photo must not be listed among the client's arquivos recebidos");
  });

  // Etapa 2.14 (conversão): the PDF of a .cdr is made in a job and downloaded from the montagem's page.
  await test("A .cdr gets its PDF, downloadable from the montagem's page", async () => {
    const cdr = path.join(pasta, `${nomes.vetorial}.cdr`);
    fs.copyFileSync(path.join(__dirname, "..", "spec", "fixtures", "files", "montagem-vetorial.cdr"), cdr);
    await page.goto(`${BASE_URL}/clients/${clienteUuid}`);
    await enviar(cdr);
    const card = page.locator("#arquivos-recebidos .stamp-card").filter({ hasText: nomes.vetorial });
    await card.waitFor({ timeout: 10000 });
    await card.locator("a").first().click();
    const baixar = page.locator("#pdf-baixar");
    await baixar.waitFor({ timeout: 30000 });
    const resposta = await page.request.get(new URL(await baixar.getAttribute("href"), page.url()).href);
    if (resposta.status() !== 200 || !resposta.headers()["content-type"].includes("application/pdf")) throw new Error(`PDF download answered ${resposta.status()} ${resposta.headers()["content-type"]}`);
    if (!(await resposta.body()).subarray(0, 5).toString().startsWith("%PDF-")) throw new Error("The downloaded file is not a PDF");
    // The preview made from the PDF is what the gallery card shows.
    await page.goto(`${BASE_URL}/arquivos`);
    await page.locator(".stamp-card").filter({ hasText: nomes.vetorial }).locator(`img[alt="${nomes.vetorial}"]`).waitFor({ timeout: 10000 });
  });

  // Etapa 2.14 (montagem vetorial): areas dragged over the PDF become photos of the pendências list.
  await test("Areas marked over the montagem's PDF become photos in /pendencias", async () => {
    await page.goto(`${BASE_URL}/clients/${clienteUuid}`);
    await page.locator("#arquivos-recebidos .stamp-card").filter({ hasText: nomes.vetorial }).locator("a").first().click();
    await page.locator("#pdf-marcar-areas").click();
    const imagem = page.locator(".recortes-imagem");
    await imagem.waitFor({ timeout: 10000 });
    const caixa = await imagem.boundingBox();
    await page.mouse.move(caixa.x + caixa.width * 0.1, caixa.y + caixa.height * 0.1);
    await page.mouse.down();
    await page.mouse.move(caixa.x + caixa.width * 0.6, caixa.y + caixa.height * 0.6, { steps: 5 });
    await page.mouse.up();
    await page.getByRole("button", { name: "Gerar 1 foto" }).click();
    await page.waitForURL(/\/pendencias/);
    // The page refreshes itself when the job ends; wait for the photo, not for time.
    await page.locator("[data-foto]").filter({ hasText: `${nomes.vetorial}-area-01` }).waitFor({ timeout: 60000 });
  });

  await test("A .cdr libcdr can't read shows the failed state and a way to try again", async () => {
    await page.goto(`${BASE_URL}/clients/${clienteUuid}`);
    const card = page.locator("#arquivos-recebidos .stamp-card").filter({ hasText: nomes.cdr });
    await card.locator("a").first().click();
    await page.locator("#pdf-falhou").waitFor({ timeout: 30000 });
    await page.locator("#pdf-gerar").waitFor({ timeout: 5000 });
  });

  await test("A .ai with no photo says nothing was extracted", async () => {
    await page.goto(`${BASE_URL}/clients/${clienteUuid}`);
    const card = page.locator("#arquivos-recebidos .stamp-card").filter({ hasText: nomes.montagem });
    await card.locator("a").first().click();
    await page.locator("#montagem-falhou, #montagem-sem-fotos").waitFor({ timeout: 30000 });
  });

  await test("The gallery still finds it, so a montagem sent there without a client is never lost", async () => {
    await page.goto(`${BASE_URL}/arquivos`);
    await page.locator(".stamp-card").filter({ hasText: nomes.montagem }).waitFor({ timeout: 10000 });
  });

  // Regression (08/12/2026): a .cdr sent here, with a kind of work (calçado…)
  // chosen, was given an arte and stuck in that flow instead of being a complemento.
  await test("A .cdr sent through the gallery is a complemento: no arte, no kind of work", async () => {
    const cdr = path.join(pasta, `${nomes.galeria}.cdr`);
    fs.copyFileSync(path.join(__dirname, "..", "spec", "fixtures", "files", "montagem.cdr"), cdr);
    await page.goto(`${BASE_URL}/arquivos`);
    await uploadFileAndWait(page, cdr);
    const card = page.locator(".stamp-card").filter({ hasText: nomes.galeria });
    await card.first().waitFor({ timeout: 10000 });
    await card.first().locator("a").first().click();
    await page.locator("#fotos-da-montagem").waitFor({ timeout: 10000 });
    // Absence on purpose: reference material has no arte (no kind-of-work box, no arte files).
    if (await page.locator(".tipo-da-arte-atual").count() !== 0) throw new Error("A complemento must not show an arte's kind of work or files");
  });

  await test("A file that is not a montagem is refused with the expected types", async () => {
    const tif = path.join(pasta, `${nomes.montagem}.tif`);
    fs.writeFileSync(tif, "x");
    await page.goto(`${BASE_URL}/clients/${clienteUuid}`);
    await page.locator('#form-recebido input[type="file"]').evaluate((el) => el.removeAttribute("accept"));
    await enviar(tif);
    await page.getByText("expected .cdr or .ai").waitFor({ timeout: 5000 });
  });

  fs.rmSync(pasta, { recursive: true, force: true });
});
