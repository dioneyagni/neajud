const path = require("path");
const fs = require("fs");
const os = require("os");
const { BASE_URL, runSpec } = require("./support/runner");

// Etapa 2.14 (1/3): the montagem a cliente sent (.cdr/.ai) is kept on his page
// as a complemento — never an arte; the gallery still lists it (nothing sent
// there is lost) but the client's arquivos count doesn't take it.
runSpec("Client page: arquivos recebidos", async ({ page, test }) => {
  const UNIQ = `RC${Date.now()}`;
  const nomes = { cliente: `Recebidos Client ${UNIQ}`, montagem: `e2e-montagem-${UNIQ}` };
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

  await test("The gallery still finds it, so a montagem sent there without a client is never lost", async () => {
    await page.goto(`${BASE_URL}/arquivos`);
    await page.locator(".stamp-card").filter({ hasText: nomes.montagem }).waitFor({ timeout: 10000 });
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
