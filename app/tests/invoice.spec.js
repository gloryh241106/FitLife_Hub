import { test, expect } from '@playwright/test';

test('P4.05: draft transfers invoice, amount and source to KB04 without auto-payment', async ({ page }) => {
  await page.goto('/');
  await page.getByRole('link', { name: /Lập hóa đơn/ }).click();
  await page.getByLabel('Mã hóa đơn mới').fill('930050055');
  await page.getByLabel('Mã chi tiết mới').fill('930050056');
  await page.getByLabel('Giảm giá (%)').fill('12.25');
  await page.getByRole('button', { name: 'Lập hóa đơn', exact: true }).click();
  await expect(page.getByText('Chưa thanh toán', { exact: true })).toBeVisible();
  await page.getByRole('button', { name: /Thanh toán KB04/ }).click();
  await expect(page.getByLabel('Mã hóa đơn đã lập')).toHaveValue('930050055');
  await expect(page.getByLabel('Tham chiếu nguồn')).toHaveValue('HD-930050055');
  await expect(page.getByLabel('Số tiền thanh toán')).toHaveValue('175500');
  await expect(page.getByRole('button', { name: 'Chạy KB04 · Opt' })).toBeVisible();
  await expect(page.getByText('THANH_CONG')).toHaveCount(0);
});
