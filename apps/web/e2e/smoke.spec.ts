import { expect, test } from '@playwright/test';

test('home page renders', async ({ page }) => {
  await page.goto('/');
  await expect(page.getByRole('heading', { name: 'Business, connected.' })).toBeVisible();
});

test('web health check responds', async ({ request }) => {
  const res = await request.get('/healthz');
  expect(res.ok()).toBe(true);
});

test('API is reachable through the same-origin rewrite', async ({ request }) => {
  const res = await request.get('/api/v1/health/live');
  expect(res.ok()).toBe(true);
  expect(await res.json()).toEqual({ status: 'ok' });
});
