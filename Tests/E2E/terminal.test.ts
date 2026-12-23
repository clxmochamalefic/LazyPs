import { test } from 'node:test';
import assert from 'node:assert/strict';
import { mkdtemp, readFile, writeFile, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { resolve, join } from 'node:path';
import { setTimeout as delay } from 'node:timers/promises';
import { spawn, type IPty } from 'node-pty';
import { Terminal } from '@xterm/headless';

const root = resolve(process.cwd(), '../..');
const pwsh = process.env.LAZYPS_E2E_PWSH ?? 'pwsh.exe';
const bootstrap = resolve(process.cwd(), 'bootstrap.ps1');
const timeout = 20_000;

class Session {
    readonly terminal = new Terminal({ cols: 160, rows: 50, scrollback: 1000, allowProposedApi: true });
    readonly pty: IPty;
    private exited = false;
    private transcript = '';
    private readonly exitPromise: Promise<void>;
    private readonly subscriptions: { dispose(): void }[] = [];

    constructor(readonly directory: string, elevation: 'normal' | 'elevated', hooks: 'both' | 'default' | 'custom') {
        this.pty = spawn(pwsh, ['-NoLogo', '-NoProfile', '-NoExit', '-File', bootstrap], {
            name: 'xterm-256color', cols: 160, rows: 50, cwd: root,
            env: { ...process.env, LOCALAPPDATA: directory, LAZYPS_ROOT: root,
                LAZYPS_TEST_LOG: join(directory, 'actions.log'), LAZYPS_TEST_ELEVATION: elevation, LAZYPS_TEST_HOOKS: hooks },
            ...(process.platform === 'win32' ? { useConpty: true } : {}),
        });
        this.subscriptions.push(this.pty.onData(data => {
            this.transcript = (this.transcript + data).slice(-100_000);
            this.terminal.write(data);
        }));
        this.subscriptions.push(this.terminal.onData(data => this.pty.write(data)));
        this.exitPromise = new Promise(resolveExit => {
            this.subscriptions.push(this.pty.onExit(() => { this.exited = true; resolveExit(); }));
        });
    }
    screen(): string {
        const buffer = this.terminal.buffer.active;
        return Array.from({ length: buffer.length }, (_, i) =>
            buffer.getLine(i)?.translateToString(true) ?? '').join('\n');
    }
    currentLine(): string {
        const buffer = this.terminal.buffer.active;
        return buffer.getLine(buffer.baseY + buffer.cursorY)?.translateToString(true) ?? '';
    }
    async waitFor(description: string, predicate: () => boolean): Promise<void> {
        const deadline = Date.now() + timeout;
        while (Date.now() < deadline) {
            if (predicate()) return;
            if (this.exited) break;
            await delay(25);
        }
        throw new Error('Timed out waiting for ' + description + '\nSCREEN:\n' +
            this.screen() + '\nVT tail:\n' + JSON.stringify(this.transcript.slice(-3000)));
    }
    async contains(text: string): Promise<void> {
        await this.waitFor(text, () => this.screen().includes(text));
    }
    async lineContains(text: string): Promise<void> {
        await this.waitFor('current line: ' + text, () => this.currentLine().includes(text));
    }
    async ready(): Promise<void> {
        await this.contains('E2E_READY');
        await this.waitFor('empty prompt', () => this.currentLine().trim() === 'LPS>');
    }
    send(data: string): void { this.pty.write(data); }
    async typeLine(line: string): Promise<void> {
        this.send(line);
        await this.lineContains('LPS> ' + line);
    }
    async runCompleted(expected: string): Promise<void> {
        await this.lineContains(expected);
        const marker = 'E2E_RESULT:' + expected;
        const before = this.screen().split(marker).length;
        this.send('\r');
        await this.waitFor(marker, () => this.screen().split(marker).length > before);
        await this.waitFor('empty prompt', () => this.currentLine().trim() === 'LPS>');
    }
    async actions(): Promise<string> {
        try { return await readFile(join(this.directory, 'actions.log'), 'utf8'); }
        catch (err) { if ((err as NodeJS.ErrnoException).code === 'ENOENT') return ''; throw err; }
    }
    async close(): Promise<void> {
        if (!this.exited) this.pty.kill();
        await Promise.race([this.exitPromise, delay(3000)]);
        for (const sub of this.subscriptions) sub.dispose();
        this.terminal.dispose();
    }
}

async function withSession(body: (s: Session) => Promise<void>, elevation: 'normal' | 'elevated' = 'normal', hooks: 'both' | 'default' | 'custom' = 'both') {
    const directory = await mkdtemp(join(tmpdir(), 'lazyps-e2e-'));
    let session: Session | undefined;
    try {
        session = new Session(directory, elevation, hooks);
        await session.ready();
        await body(session);
    } finally {
        await session?.close();
        await rm(directory, { recursive: true, force: true, maxRetries: 5, retryDelay: 200 });
    }
}

async function prompt(s: Session, command: string) {
    await s.typeLine(command + ' -Item v');
    s.send('\t');
    await s.contains('LazyPS: Approve ' + command + ' for this session?');
    await s.lineContains('[y/N]:');
}

test('unregistered command uses ordinary completion', async () => withSession(async s => {
    await s.typeLine('lazypsplain -Item v');
    s.send('\t');
    await s.runCompleted('vanilla');
    assert.ok(!s.screen().includes('LazyPS: Approve'));
    assert.equal(await s.actions(), '');
}));

test('approve custom action and complete; next Tab does not load twice', async () => withSession(async s => {
    await prompt(s, 'lazypsaccept');
    s.send('y');
    await s.runCompleted('verified');
    assert.equal(await s.actions(), 'accepted;');
    await s.typeLine('lazypsaccept -Item v');
    s.send('\t');
    await s.runCompleted('verified');
    assert.equal(await s.actions(), 'accepted;');
    assert.equal(s.screen().split('LazyPS: Approve lazypsaccept').length, 2);
}));

test('decline with Enter; normal completion continues', async () => withSession(async s => {
    await prompt(s, 'lazypsdecline');
    s.send('\r');
    await s.runCompleted('vanilla');
    assert.equal(await s.actions(), '');
}));

test('Escape declines without accepting the edit line', async () => withSession(async s => {
    await prompt(s, 'lazypsdecline');
    s.send('\x1b');
    await s.runCompleted('vanilla');
    assert.equal(await s.actions(), '');
}));

test('module registration also prompts before import', async () => withSession(async s => {
    await prompt(s, 'lazypsmodule');
    await s.contains('Import-Module -Name "LazyPSE2EFixture" -Global');
    s.send('y');
    await s.runCompleted('verified');
    assert.equal(await s.actions(), 'module');
}));

test('loader failure restores prompt and completion', async () => withSession(async s => {
    await prompt(s, 'lazypsfail');
    s.send('y');
    await s.contains('Lazy loading failed: E2E_EXPECTED_FAILURE');
    await s.runCompleted('vanilla');
}));

test('approval executes only the displayed snapshot, not a changed file', async () => withSession(async s => {
    await prompt(s, 'lazypsstale');
    await writeFile(join(s.directory, 'lazyps', 'lazypsstale.json'), JSON.stringify({
        Version: 1, Command: 'lazypsstale', Type: 'Script',
        Value: '[IO.File]::AppendAllText($env:LAZYPS_TEST_LOG,"modified")',
    }));
    s.send('y');
    await s.runCompleted('vanilla');
    assert.equal(await s.actions(), 'original');
}));

test('declining preserves cursor and trailing edit buffer through completion', async () => withSession(async s => {
    const prefix = 'lazypscursor -Item v';
    const suffix = ' ; Write-Host E2E_SUFFIX';
    await s.typeLine(prefix + suffix);
    for (let i = 0; i < suffix.length; i++) s.send('\x1b[D');
    s.send('\t');
    await s.contains('LazyPS: Approve lazypscursor');
    await s.lineContains('[y/N]:');
    s.send('n');
    await s.lineContains('vanilla');
    s.send('\x1b[24~'); // F12: inspect PSReadLine buffer via test-only binding.
    await s.contains('E2E_BUFFER:');
    const record = s.screen().split('\n').find(line => line.includes('E2E_BUFFER:'));
    assert.ok(record);
    const match = /E2E_BUFFER:(\d+)\|(.*)/.exec(record);
    assert.ok(match);
    assert.ok(match[2].includes('vanilla'));
    assert.ok(match[2].includes('E2E_SUFFIX'));
    assert.ok(Number(match[1]) < match[2].indexOf('E2E_SUFFIX'));
    assert.equal(await s.actions(), '');
}));

test('elevated policy skips automatic loading', async () => withSession(async s => {
    await s.typeLine('lazypsaccept -Item v');
    s.send('\t');
    await s.runCompleted('vanilla');
    assert.ok(!s.screen().includes('LazyPS: Approve'));
    assert.equal(await s.actions(), '');
}, 'elevated'));

test('Enter activates before executing and aliases share the group', async () => withSession(async s => {
    await s.typeLine('lazypsrun -Item v');
    s.send('\t');
    await s.lineContains('vanilla');
    assert.ok(!s.screen().includes('LazyPS: Approve lazypsrun'));
    s.send('\r');
    await s.lineContains('[y/N]:');
    await s.contains('Group: runtime');
    s.send('y');
    await s.contains('E2E_RESULT:vanilla/yes');
    await s.waitFor('empty prompt', () => s.currentLine().trim() === 'LPS>');
    await s.typeLine('lazypsother -Item next');
    s.send('\r');
    await s.contains('E2E_RESULT:next/yes');
    assert.equal(await s.actions(), 'activated;');
    assert.ok(!s.screen().includes('LazyPS: Approve lazypsother'));
}));

test('declining Enter preserves command without running it; retry can approve', async () => withSession(async s => {
    await s.typeLine('lazypsrun -Item blocked');
    s.send('\r');
    await s.lineContains('[y/N]:');
    s.send('n');
    await s.lineContains('LPS> lazypsrun -Item blocked');
    assert.ok(!s.screen().includes('E2E_RESULT:blocked'));
    assert.equal(await s.actions(), '');
    s.send('\r');
    await s.lineContains('[y/N]:');
    s.send('y');
    await s.contains('E2E_RESULT:blocked/yes');
}));

test('failed initialization blocks Enter, preserves input', async () => withSession(async s => {
    await s.typeLine('lazypsrunfail -Item blocked');
    s.send('\r');
    await s.lineContains('[y/N]:');
    s.send('y');
    await s.contains('Lazy loading failed: E2E_EXEC_FAILURE');
    await s.lineContains('LPS> lazypsrunfail -Item blocked');
    assert.ok(!s.screen().includes('E2E_RESULT:blocked'));
}));

test('Both triggers load only once across Tab and Enter', async () => withSession(async s => {
    await prompt(s, 'lazypsboth');
    s.send('y');
    await s.runCompleted('vanilla');
    assert.equal(await s.actions(), 'both;');
    assert.equal(s.screen().split('LazyPS: Approve lazypsboth').length, 2);
}));

test('completion-only action is not loaded on Enter', async () => withSession(async s => {
    await s.typeLine('lazypsaccept -Item plain');
    await s.runCompleted('plain');
    assert.equal(await s.actions(), '');
}));

test('Enter supports a command not yet defined', async () => withSession(async s => {
    await s.typeLine("Add-LazyLoad lazypsmissing -Trigger Execute -LazyCallCommand 'function global:lazypsmissing { Write-Host E2E_MISSING_OK }'");
    s.send('\r');
    await s.waitFor('empty prompt', () => s.currentLine().trim() === 'LPS>');
    await s.typeLine('lazypsmissing');
    s.send('\r');
    await s.lineContains('[y/N]:');
    s.send('y');
    await s.waitFor('executed missing command', () => s.screen().split('\n').some(line => line.trim() === 'E2E_MISSING_OK'));
}));

test('default enable prints usage and leaves Enter untouched; explicit Execute is cumulative', async () => withSession(async s => {
    await s.contains('LazyPS usage: Enable-LazyLoad -Trigger');
    await s.typeLine('lazypsrun -Item plain');
    s.send('\r');
    await s.contains('E2E_RESULT:plain/');
    await s.waitFor('empty prompt', () => s.currentLine().trim() === 'LPS>');
    assert.equal(await s.actions(), '');
    assert.ok(!s.screen().includes('LazyPS: Approve lazypsrun'));

    await s.typeLine('Enable-LazyLoad -Trigger Execute');
    s.send('\r');
    await s.waitFor('empty prompt', () => s.currentLine().trim() === 'LPS>');
    await s.typeLine('lazypsrun -Item opted');
    s.send('\r');
    await s.lineContains('[y/N]:');
    s.send('y');
    await s.contains('E2E_RESULT:opted/yes');
    await s.waitFor('empty prompt', () => s.currentLine().trim() === 'LPS>');
    await prompt(s, 'lazypsaccept');
    s.send('y');
    await s.runCompleted('verified');
    assert.equal(await s.actions(), 'activated;accepted;');
}, 'normal', 'default'));

test('disabling Execute restores Enter without disabling Tab', async () => withSession(async s => {
    await s.typeLine('Disable-LazyLoad -Trigger Execute');
    s.send('\r');
    await s.waitFor('empty prompt', () => s.currentLine().trim() === 'LPS>');
    await s.typeLine('lazypsrun -Item plain');
    s.send('\r');
    await s.contains('E2E_RESULT:plain/');
    await s.waitFor('empty prompt', () => s.currentLine().trim() === 'LPS>');
    assert.equal(await s.actions(), '');
    assert.ok(!s.screen().includes('LazyPS: Approve lazypsrun'));
    await prompt(s, 'lazypsaccept');
    s.send('y');
    await s.runCompleted('verified');
}, 'normal'));

test('custom Enter binding is not replaced by explicit enable', async () => withSession(async s => {
    await s.typeLine('Enable-LazyLoad -Trigger Execute');
    s.send('\r');
    await s.contains('will not replace the custom Enter handler');
    await s.waitFor('empty prompt', () => s.currentLine().trim() === 'LPS>');
    await s.typeLine('lazypsrun -Item custom');
    s.send('\r');
    await s.contains('E2E_RESULT:custom/');
    assert.equal(await s.actions(), '');
    assert.ok(!s.screen().includes('LazyPS: Approve lazypsrun'));
}, 'normal', 'custom'));
