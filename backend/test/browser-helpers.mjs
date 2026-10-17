/** Flutter CanvasKit exposes off-screen semantics; scroll the painted viewport. */
export async function reveal(page, locator, click = true) {
  for (let i = 0; i < 100; i++) {
    const box = await locator.count() === 1 ? await locator.boundingBox() : null;
    const bottom = await page.getByRole('tab').count() ? 72 : 2;
    if (box && box.y >= 58 && box.y + box.height <= page.viewportSize().height - bottom) {
      if (click) { await locator.click(); await page.mouse.move(0,60); }
      return;
    }
    await page.mouse.move(page.viewportSize().width / 2, Math.min(430,page.viewportSize().height/2));
    await page.mouse.wheel(0, box && box.y < 58 ? -260 : 260);
    await page.waitForTimeout(120);
  }
  throw new Error('Could not reach ' + locator);
}
export async function openCollection(page, name, learnLabel = /Learn/) {
  await page.getByRole('tab', {name: learnLabel}).click();
  await reveal(page, page.getByRole('button', {name, exact:true}));
}

/** Fresh profiles show the welcome screen; returning guest profiles open Home. */
export async function enterGuestIfNeeded(page) {
  const guest = page.getByRole('button', { name: 'Continue as guest', exact: true });
  const home = page.getByRole('tab', { name: /^Home/ });
  await guest.or(home).first().waitFor({ state: 'visible', timeout: 60000 });
  if (await guest.isVisible()) await guest.click();
  await home.waitFor();
}
