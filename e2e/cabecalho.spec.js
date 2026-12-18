// Reestilização PR 1: the header's menu. From 1024 px up the links sit in the
// bar; below it they hide behind the button and open as a panel.
const { BASE_URL, runSpec } = require("./support/runner");

runSpec("Cabeçalho E2E Tests", async ({ page, test }) => {
  const painel = () => page.locator("header .header-nav");
  const botao = () => page.locator("header .header-menu-botao");

  await test("On a wide screen the links are in the bar and there is no menu button", async () => {
    await page.setViewportSize({ width: 1280, height: 800 });
    await page.goto(`${BASE_URL}/clients`);
    if (!(await painel().isVisible())) throw new Error("The links should show on a wide screen");
    if (await botao().isVisible()) throw new Error("The menu button should be hidden on a wide screen");
  });

  await test("On a phone the menu opens from the button, closes with Esc and a link navigates", async () => {
    await page.setViewportSize({ width: 390, height: 800 });
    await page.goto(`${BASE_URL}/clients`);
    if (await painel().isVisible()) throw new Error("The links should start hidden on a phone");
    await botao().click();
    await painel().waitFor({ state: "visible" });
    if ((await botao().getAttribute("aria-expanded")) !== "true") throw new Error("aria-expanded should be true when open");
    await page.keyboard.press("Escape");
    await painel().waitFor({ state: "hidden" });
    await botao().click();
    await page.locator(".header-nav summary", { hasText: "Hoje" }).click();
    await page.locator('header .header-nav a:has-text("Painel")').click();
    await page.waitForURL("**/painel");
  });

  await test("The page is never wider than the phone with the menu open", async () => {
    await botao().click();
    await painel().waitFor({ state: "visible" });
    const largura = await page.evaluate(() => document.documentElement.scrollWidth);
    if (largura > 390) throw new Error(`Page is ${largura}px wide on a 390px screen`);
    await page.setViewportSize({ width: 1280, height: 800 });
  });

  await test("On a wide screen a group opens as a dropdown with its links, and the dock is hidden", async () => {
    await page.setViewportSize({ width: 1280, height: 800 });
    await page.goto(`${BASE_URL}/clients`);
    const grupo = page.locator(".grupo-menu", { has: page.locator("summary", { hasText: "Cadastros" }) });
    if (await grupo.locator("a", { hasText: "Clientes" }).isVisible()) throw new Error("The dropdown should start closed");
    await grupo.locator("summary").click();
    await grupo.locator("a", { hasText: "Clientes" }).waitFor({ state: "visible" });
    // isVisible() is true even when an ancestor's overflow clips the list (it did, 18/12/2026):
    // what proves it is the link being the element on top at its own position.
    const aoTopo = await grupo.locator("a", { hasText: "Clientes" }).evaluate((link) => {
      const caixa = link.getBoundingClientRect();
      const topo = document.elementFromPoint(caixa.x + caixa.width / 2, caixa.y + caixa.height / 2);
      return link.contains(topo);
    });
    if (!aoTopo) throw new Error("The dropdown's link is hidden under or clipped by something else");
    if (await page.locator(".d-dock").isVisible()) throw new Error("The dock should be hidden on a wide screen");
  });

  await test("On a phone the dock shows the função's shortcuts and Menu opens the panel", async () => {
    await page.setViewportSize({ width: 390, height: 800 });
    await page.goto(`${BASE_URL}/clients`);
    await page.locator(".d-dock").waitFor({ state: "visible" });
    await page.locator('.d-dock a:has-text("Galeria")').waitFor({ state: "visible" });
    await page.locator('.d-dock button:has-text("Menu")').click();
    await painel().waitFor({ state: "visible" });
    await page.locator(".header-nav summary", { hasText: "Cadastros" }).click();
    await page.locator('.header-nav a:has-text("Clientes")').waitFor({ state: "visible" });
    await page.setViewportSize({ width: 1280, height: 800 });
  });
});
