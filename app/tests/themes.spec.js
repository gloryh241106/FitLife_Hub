import { test, expect } from '@playwright/test';
import { mkdir } from 'node:fs/promises';
import { fileURLToPath } from 'node:url';

const evidence = fileURLToPath(new URL('../../docs/evidence/P4.01/Themes/', import.meta.url));
const palettes = [
  { key: 'pink', label: 'Hồng ngân hà', file: 'Pink' },
  { key: 'honey', label: 'Vàng nâu mật ong', file: 'Honey' },
  { key: 'blue', label: 'Xanh lam mây trời', file: 'Blue' },
  { key: 'green', label: 'Xanh lục vườn ngọc', file: 'Green' },
];

test('theme choice preserves form, result and Base/Opt; persists across reloads', async ({ page }) => {
  const errors = [];
  let runs = 0;
  page.on('pageerror', error => errors.push(error.message));
  page.on('request', request => { if (request.method() === 'POST' && request.url().endsWith('/run')) runs++; });
  await page.setViewportSize({ width: 1440, height: 1100 });
  await page.goto('/#KB03');
  await expect(page.locator('html')).toHaveAttribute('data-theme', 'pink');
  const pink = page.getByRole('button', { name: 'Hồng ngân hà' });
  await expect(pink).toHaveAttribute('aria-pressed', 'true');
  await page.getByLabel('Tham chiếu nguồn').fill('THEME-PRESERVES-INPUT');
  await page.getByRole('button', { name: 'Chạy KB03 · Base' }).click();
  await expect(page.getByText('THANH_CONG', { exact: true })).toBeVisible();
  const formBefore = await page.locator('.parameter-panel').boundingBox();
  const headingBefore = await page.locator('.page-heading').boundingBox();
  await mkdir(evidence, { recursive: true });
  await page.screenshot({ path: `${evidence}/Pink_Desktop.png`, fullPage: true, animations: 'disabled' });
  for (const theme of palettes.slice(1)) {
    const choice = page.getByRole('button', { name: theme.label });
    await choice.click();
    await expect(page.locator('html')).toHaveAttribute('data-theme', theme.key);
    await expect(choice).toHaveAttribute('aria-pressed', 'true');
    await expect(page.getByLabel('Tham chiếu nguồn')).toHaveValue('THEME-PRESERVES-INPUT');
    await expect(page.getByText('THANH_CONG', { exact: true })).toBeVisible();
    await expect(page.getByRole('button', { name: 'Chạy KB03 · Base' })).toBeVisible();
    expect(runs).toBe(1);
    expect(await page.locator('.parameter-panel').boundingBox()).toEqual(formBefore);
    expect(await page.locator('.page-heading').boundingBox()).toEqual(headingBefore);
    await page.screenshot({ path: `${evidence}/${theme.file}_Desktop.png`, fullPage: true, animations: 'disabled' });
  }
  await page.reload();
  await expect(page.locator('html')).toHaveAttribute('data-theme', 'green');
  await expect(page.getByRole('button', { name: 'Xanh lục vườn ngọc' })).toHaveAttribute('aria-pressed', 'true');
  await page.getByRole('button', { name: 'Xanh lam mây trời' }).click();
  await page.reload();
  await expect(page.locator('html')).toHaveAttribute('data-theme', 'blue');
  await pink.focus();
  await page.keyboard.press('Enter');
  await expect(page.locator('html')).toHaveAttribute('data-theme', 'pink');
  await page.reload();
  await expect(page.locator('html')).toHaveAttribute('data-theme', 'pink');
  expect(errors).toEqual([]);
});

for (const theme of palettes) {
  test(`${theme.key}: mobile controls, catalog and results stay usable without page overflow`, async ({ page }) => {
    await page.setViewportSize({ width: 390, height: 844 });
    await page.goto('/#KB04');
    await page.getByRole('button', { name: theme.label }).click();
    await expect(page.locator('html')).toHaveAttribute('data-theme', theme.key);
    await page.getByRole('button', { name: 'Chạy KB04 · Base' }).click();
    await expect(page.getByText('THANH_CONG', { exact: true })).toBeVisible();
    expect(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth)).toBe(true);
    expect((await page.locator('.skip-link').boundingBox()).y).toBeLessThan(-20);
    await expect(page.locator('.skip-link')).toHaveCSS('opacity', '0');
    await page.evaluate(() => window.scrollTo(0, 0));
    await expect.poll(() => page.evaluate(() => scrollY)).toBe(0);
    await mkdir(evidence, { recursive: true });
    await page.screenshot({ path: `${evidence}/${theme.file}_Mobile.png`, fullPage: true, animations: 'disabled' });
    await page.getByRole('button', { name: 'Mở danh sách kịch bản' }).click();
    await page.getByRole('link', { name: 'Sản phẩm & tồn kho' }).click();
    await expect(page.getByRole('heading', { level: 1 })).toHaveText('Mọi sản phẩm, một góc nhìn.');
    await page.getByRole('button', { name: 'Tồn kho', exact: true }).click();
    await expect(page.getByRole('cell', { name: 'SP01', exact: true })).toBeVisible();
    await expect(page.locator('html')).toHaveAttribute('data-theme', theme.key);
    expect(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth)).toBe(true);
    await page.evaluate(() => window.scrollTo(0, document.documentElement.scrollHeight));
    await page.getByRole('button', { name: 'Mở danh sách kịch bản' }).click();
    await expect(page.locator('.sidebar')).toBeVisible();
    expect((await page.locator('.sidebar').boundingBox()).y).toBe(86);
    await page.getByRole('link', { name: '03 Flash sale' }).click();
    await expect(page.getByRole('heading', { level: 1 })).toHaveText('Flash sale');
    await page.setViewportSize({ width: 320, height: 700 });
    expect(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth)).toBe(true);
    for (const option of palettes) await expect(page.getByRole('button', { name: option.label })).toBeInViewport();
  });
}

test('reduced motion disables twinkling and floating; theme works without localStorage', async ({ page }) => {
  await page.emulateMedia({ reducedMotion: 'reduce' });
  await page.addInitScript(() => {
    Object.defineProperty(window, 'localStorage', { get() { throw new Error('Storage unavailable'); } });
  });
  await page.goto('/');
  await expect(page.getByRole('heading', { level: 1 })).toHaveText('Flash sale');
  await expect(page.locator('html')).toHaveAttribute('data-theme', 'pink');
  await page.locator('.skip-link').focus();
  await expect(page.locator('.skip-link')).toHaveCSS('opacity', '1');
  await page.keyboard.press('Enter');
  await expect(page.locator('#main')).toBeFocused();
  await expect(page.locator('.skip-link')).toHaveCSS('opacity', '0');
  await page.getByRole('button', { name: 'Vàng nâu mật ong' }).click();
  await expect(page.locator('html')).toHaveAttribute('data-theme', 'honey');
  expect(await page.locator('.sky-star').first().evaluate(el => getComputedStyle(el).animationName)).toBe('none');
  expect(await page.locator('.orbit-illustration').evaluate(el => getComputedStyle(el).animationName)).toBe('none');
  await expect(page.locator('.falling-particle').first()).toBeHidden();
  expect(await page.locator('.hero-cloud').first().evaluate(el => getComputedStyle(el).animationName)).toBe('none');
  expect(await page.locator('.hero-star').first().evaluate(el => getComputedStyle(el).animationName)).toBe('none');
});

for (const theme of palettes.map(item => item.key)) {
  test(`${theme}: sidebar stays joined to frame while workspace scrolls, falling decor stays behind controls`, async ({ page }) => {
    for (const size of [{ width: 1440, height: 700 }, { width: 1920, height: 900 }, { width: 1024, height: 680 }, { width: 800, height: 700 }]) {
      await page.setViewportSize(size);
      await page.goto('/#KB03');
      await expect(page.getByRole('heading', { level: 1 })).toHaveText('Flash sale');
      await page.getByRole('button', { name: palettes.find(item => item.key === theme).label }).click();
      for (const option of palettes) await expect(page.getByRole('button', { name: option.label })).toBeInViewport();
      await expect(page.getByText(/a softer space|a little universe|a little color|little steps/)).toHaveCount(0);
      const sidebarBefore = await page.locator('.sidebar').boundingBox();
      const brandBefore = await page.locator('.brand').boundingBox();
      const barBefore = await page.locator('.topbar').boundingBox();
      const shell = await page.locator('.app-shell').boundingBox();
      expect(Math.abs(sidebarBefore.y - shell.y - 1)).toBeLessThan(1);
      expect(Math.abs(sidebarBefore.height - shell.height + 2)).toBeLessThan(1);
      await page.locator('.workspace').hover();
      await page.mouse.wheel(0, 600);
      await expect.poll(() => page.locator('.workspace').evaluate(el => el.scrollTop)).toBeGreaterThan(50);
      expect(await page.locator('.sidebar').boundingBox()).toEqual(sidebarBefore);
      expect(await page.locator('.brand').boundingBox()).toEqual(brandBefore);
      expect(await page.locator('.topbar').boundingBox()).toEqual(barBefore);
      expect(await page.evaluate(() => scrollY)).toBe(0);
      await page.getByRole('link', { name: 'Sản phẩm & tồn kho' }).click();
      await expect(page.getByRole('heading', { level: 1 })).toHaveText('Mọi sản phẩm, một góc nhìn.');
      await page.getByRole('button', { name: 'Tồn kho', exact: true }).click();
      await expect(page.getByRole('cell', { name: 'SP01', exact: true })).toBeVisible();
    }
    expect(await page.locator('.cosmic-backdrop').evaluate(el => getComputedStyle(el).pointerEvents)).toBe('none');
    const movement = await page.locator('.falling-particle').first().evaluate(el => {
      const animation = el.getAnimations()[0];
      animation.pause(); animation.currentTime = 5000;
      const before = getComputedStyle(el).transform;
      animation.currentTime = 7000;
      return { before, after: getComputedStyle(el).transform, duration: animation.effect.getTiming().duration };
    });
    expect(movement.after).not.toBe(movement.before);
    expect(movement.duration).toBeGreaterThanOrEqual(26000);
    expect(await page.locator('.hero-sky').evaluate(el => getComputedStyle(el).pointerEvents)).toBe('none');
    const cloudMovement = await page.locator('.hero-cloud').first().evaluate(el => {
      const animation = el.getAnimations()[0]; animation.pause(); animation.currentTime = 3000;
      const before = getComputedStyle(el).transform; animation.currentTime = 8000;
      return { before, after: getComputedStyle(el).transform };
    });
    expect(cloudMovement.after).not.toBe(cloudMovement.before);
    expect(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth)).toBe(true);
    await page.setViewportSize({ width: 1440, height: 1100 });
    await page.locator('.workspace').evaluate(el => { el.scrollTop = 0; });
    await page.screenshot({ path: `${evidence}/${palettes.find(item => item.key === theme).file}_Catalog.png`, animations: 'disabled' });
  });
}
