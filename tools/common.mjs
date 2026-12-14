// SPDX-License-Identifier: MIT
// Shared paths for the in-game scenario runner (tools/game.mjs).
//
// The runner needs a Horizon game that already has this mod compiled in: the
// version folder the launcher writes for `horizon-launcher native-build .`
// (versions/native-<build>-<hash>/, holding horizon-client, horizon-ctl and the
// prepared resources). Name it in THEURGY_GAME_VERSION, or in config.json as
// {"horizonNativeVersion": "<folder>"}.
import fs from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { spawn } from 'node:child_process';
export const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const file = JSON.parse(await fs.readFile(path.join(root, 'config.json'), 'utf8').catch(() => '{}'));
const version = process.env.THEURGY_GAME_VERSION ?? file.horizonNativeVersion;
if (!version) throw new Error('Set THEURGY_GAME_VERSION (or horizonNativeVersion in config.json) to the launcher version folder built with this mod');
export const config = { ...file, horizonNativeVersion: version, horizonVersion: file.horizonVersion ?? version };
export const rustEnv = { ...process.env };
export function run(exe, args, options = {}) {
  return new Promise((resolve, reject) => {
    const child = spawn(exe, args, { cwd: root, env: rustEnv, stdio: 'inherit', ...options });
    child.on('error', reject);
    child.on('exit', code => code === 0 ? resolve() : reject(new Error(exe + ' exited ' + code)));
  });
}
