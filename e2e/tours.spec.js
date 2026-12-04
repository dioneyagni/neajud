// Primeiros passos 6/6 (03/12/2026): the page tours. The E2E server turns the
// automatic opening off (so no balloon covers another spec), so this spec
// replays the Painel's tour with the "?" and checks it is told to the server.
const { BASE_URL, runSpec } = require("./support/runner");

runSpec("Tours E2E Tests", async ({ page, test }) => {
  const balao = () => page.locator("[data-balao-tour='painel']");

  await test("The ? in the header opens the page's tour at the first step", async () => {
    await page.goto(`${BASE_URL}/painel`);
    // Absence is the point: the E2E server never opens a tour by itself.
    if (await balao().isVisible()) throw new Error("The tour opened by itself in the E2E server");
    await page.locator("[data-tour-ajuda='painel']").click();
    await balao().waitFor({ state: "visible" });
    await page.getByText(/Passo 1 de 3/).waitFor();
  });

  await test("Próximo walks the steps; Terminar closes it and the server remembers", async () => {
    await balao().getByRole("button", { name: "Próximo" }).click();
    await page.getByText(/Passo 2 de 3/).waitFor();
    await balao().getByRole("button", { name: "Próximo" }).click();
    await page.getByText(/Passo 3 de 3/).waitFor();
    const visto = page.waitForResponse((r) => r.url().endsWith("/tours") && r.request().method() === "POST");
    await balao().getByRole("button", { name: "Terminar" }).click();
    if ((await visto).status() !== 204) throw new Error("POST /tours did not answer 204");
    await balao().waitFor({ state: "hidden" });
  });

  await test("Sair do tour closes it on the first step too", async () => {
    await page.locator("[data-tour-ajuda='painel']").click();
    await balao().waitFor({ state: "visible" });
    await balao().getByRole("button", { name: "Sair do tour" }).click();
    await balao().waitFor({ state: "hidden" });
  });
});
