// Writes apps/api/.env and apps/web/.env.local from `supabase status` so a new engineer does not
// copy keys by hand. Leaves existing files alone unless --force is passed.
import { execFileSync } from 'node:child_process';
import { readFileSync, writeFileSync } from 'node:fs';

const force = process.argv.includes('--force');
const status = JSON.parse(
  execFileSync('pnpm', ['exec', 'supabase', 'status', '-o', 'json'], { encoding: 'utf8' }),
);
const secretKey = status.SECRET_KEY ?? status.SERVICE_ROLE_KEY;
const publishableKey = status.PUBLISHABLE_KEY ?? status.ANON_KEY;

function write(target, example, replacements) {
  let text = readFileSync(example, 'utf8');
  for (const [from, to] of Object.entries(replacements)) text = text.replace(from, to);
  try {
    // 'wx' creates the file atomically and fails if it exists, so there is no check-then-write race.
    writeFileSync(target, text, { flag: force ? 'w' : 'wx', mode: 0o600 });
  } catch (error) {
    if (error.code !== 'EEXIST') throw error;
    console.log(`${target} exists, skipped (use --force to overwrite)`);
    return;
  }
  console.log(`wrote ${target}`);
}

write('apps/api/.env', 'apps/api/.env.example', { 'replace-with-local-secret-key': secretKey });
write('apps/web/.env.local', 'apps/web/.env.example', {
  'replace-with-local-publishable-key': publishableKey,
});
