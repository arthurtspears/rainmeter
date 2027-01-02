// Execute only on a fresh standard hosted Windows x64 desktop after the
// pinned native build/test qualification. No raw console stream is published.
import { spawnSync } from 'node:child_process';
import { createHash } from 'node:crypto';
import { closeSync, mkdtempSync, openSync, readFileSync, statSync } from 'node:fs';
import { join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { readFrozenReference, exitCode } from './compare-replay.mjs';
import { assessCapture } from './replay-evidence.mjs';

function require(ok, message) {
    if (!ok) throw new Error(message);
}
function git(root, ...args) {
    const child = spawnSync('git', ['-C', root, ...args], { encoding: 'utf8' });
    require(child.status === 0, 'Native Git identity unavailable.');
    return child.stdout.trim();
}
function sha(path) {
    return createHash('sha256').update(readFileSync(path)).digest('hex').toUpperCase();
}
let stage = 'arguments';
function replay() {
    require(process.argv.length === 3, 'Native root argument required.');
    stage = 'environment';
    require(process.platform === 'win32' && process.arch === 'x64' &&
        process.env.GITHUB_ACTIONS === 'true' && process.env.RUNNER_ENVIRONMENT === 'github-hosted' &&
        process.env.GITHUB_REPOSITORY === 'arthurtspears/rainmeter' && process.env.RUNNER_TEMP,
        'Replay requires the authorized disposable hosted Windows x64 environment.');
    stage = 'frozen-inputs-and-native-identity';
    const root = resolve(process.argv[2]);
    const { reference, hashes } = readFrozenReference();
    const nativeCommit = git(root, 'rev-parse', 'HEAD');
    const nativeTree = git(root, 'rev-parse', 'HEAD^{tree}');
    require(nativeCommit === reference.nativeCommit && nativeTree === reference.nativeTree,
        'Native source identity differs from approved reference.');
    require(git(root, 'status', '--porcelain', '--untracked-files=all') === 'M Version.h',
        'Native checkout differs from qualified build state.');
    stage = 'native-build-hashes';
    const buildHashes = {
        exe: sha(join(root, 'BuildOut/Release64/Rainmeter.exe')),
        dll: sha(join(root, 'BuildOut/Release64/Rainmeter.dll')),
        commonTests: sha(join(root, 'BuildOut/Release64/Obj/Common_Test/Common_Test.dll')),
    };
    console.log('RM22_IDENTITY ' + JSON.stringify({ nativeCommit, nativeTree, hashes, buildHashes, node: process.version }));
    // Exclusive scratch under the runner's temporary root. Do not delete
    // or upload it; provider teardown owns these logs. Use inherited file
    // handles (not a shell, merged streams or a bounded in-memory child
    // buffer which could terminate capture at its output limit).
    stage = 'observer-launch';
    const scratch = mkdtempSync(join(process.env.RUNNER_TEMP, 'rainmeasure-replay-'));
    const stdoutPath = join(scratch, 'observer.stdout');
    const stderrPath = join(scratch, 'observer.stderr');
    const out = openSync(stdoutPath, 'wx');
    let err;
    let child;
    try {
        err = openSync(stderrPath, 'wx');
        child = spawnSync('pwsh', ['-NoProfile', '-NonInteractive', '-File',
            fileURLToPath(new URL('./Capture-ScheduledUpdate.ps1', import.meta.url)), '-NativeRoot', root],
            { stdio: ['ignore', out, err] });
    } finally {
        closeSync(out);
        if (err !== undefined) closeSync(err);
    }
    // The desktop observer has bounded lifecycle waits and the workflow
    // imposes the outer deadline. Never kill Rainmeter from this wrapper.
    stage = 'observer-output';
    require(statSync(stdoutPath).size <= 1024 * 1024, 'Observer output exceeds the bounded replay protocol.');
    const stdout = readFileSync(stdoutPath, 'utf8');
    stage = 'comparison';
    const { result, records } = assessCapture(reference.records, stdout, child.status, hashes, buildHashes);
    for (const record of records) console.log('RM22_RECORD ' + JSON.stringify(record));
    console.log('RM22_RESULT ' + JSON.stringify(result));
    return exitCode(result);
}

try {
    process.exitCode = replay();
} catch {
    // Do not publish exception stack/path, raw console output or user state.
    console.log('RM22_RESULT ' + JSON.stringify({
        status: 'INVALID_EVIDENCE', diagnostic: { code: 'REPLAY_PREFLIGHT_OR_TRANSPORT', phase: stage },
    }));
    process.exitCode = 2;
}
