#!/usr/bin/env node
// Release-Ablauf: Version erhöhen → Paket bauen → Commit und Tag pushen → GitHub-Release-Entwurf anlegen.
//
// Aufruf:
//   npm run release          # patch: 0.1.0 → 0.1.1
//   npm run release minor    # minor: 0.1.0 → 0.2.0
//   npm run release major    # major: 0.1.0 → 1.0.0
//   npm run release 0.1.0    # feste Version
//   npm run release -- --minor   (Flag-Schreibweise, -- ist nötig, damit npm das Flag durchreicht)
//
// Schlägt der Build oder die Signierung fehl, wird die Versionserhöhung (Commit + Tag) lokal
// zurückgenommen. Gepusht wird erst nach erfolgreichem Build.
//
// Signierung: Ist der SafeNet-USB-Token eingesteckt und `winsign` (svws-sign-linux) verfügbar,
// wird der Windows-Installer vor dem Upload signiert. Die PIN wird einmal verdeckt abgefragt
// (oder aus der Umgebungsvariable TOKEN_PIN übernommen), nur an den Signierprozess weitergegeben
// und nirgends gespeichert. Ohne Token wird mit Warnung unsigniert veröffentlicht;
// `--no-sign` überspringt die Signierung ausdrücklich.
//   npm run release -- --no-sign
// Die Signierbefehle lassen sich über SIGN_CMD (Standard: winsign) und SAFENET_MODULE
// (Standard: /usr/lib/libeToken.so) anpassen.

import { execSync, spawnSync } from 'node:child_process'
import { existsSync, readFileSync } from 'node:fs'
import { homedir } from 'node:os'
import { join } from 'node:path'
import { createInterface } from 'node:readline'

const BUMP_TYPES = ['patch', 'minor', 'major']
const VERSION_PATTERN = /^\d+\.\d+\.\d+$/

function run(cmd) {
  execSync(cmd, { stdio: 'inherit' })
}

function output(cmd) {
  return execSync(cmd, { encoding: 'utf8' }).trim()
}

function fail(message) {
  console.error(`\n✖ ${message}`)
  process.exit(1)
}

function readVersion() {
  return JSON.parse(readFileSync(new URL('../package.json', import.meta.url), 'utf8')).version
}

// ── Parameter ────────────────────────────────────────────────────────────────

const rawArgs = process.argv.slice(2).map(a => a.replace(/^-+/, ''))
const noSign = rawArgs.includes('no-sign')
const args = rawArgs.filter(a => a !== 'no-sign')
const unknown = args.filter(a => !BUMP_TYPES.includes(a) && !VERSION_PATTERN.test(a))
if (unknown.length > 0 || args.length > 1) {
  fail(`Unbekannter Parameter: ${process.argv.slice(2).join(' ')}\n  Erlaubt: ${BUMP_TYPES.join(' | ')} | <x.y.z> (Standard: patch), optional --no-sign`)
}
const bump = args[0] ?? 'patch'

// ── Vorabprüfungen (bevor irgendetwas verändert wird) ────────────────────────

if (output('git status --porcelain') !== '') {
  fail('Das Arbeitsverzeichnis enthält nicht committete Änderungen. Bitte zuerst committen.')
}
try {
  output('gh auth status')
} catch {
  fail('Die GitHub CLI ist nicht installiert oder nicht angemeldet. Bitte zuerst `gh auth login` ausführen.')
}
const branch = output('git rev-parse --abbrev-ref HEAD')
try {
  output('git rev-parse --abbrev-ref --symbolic-full-name @{u}')
} catch {
  fail(`Der Branch "${branch}" hat keinen Upstream auf GitHub. Bitte zuerst \`git push -u origin ${branch}\` ausführen.`)
}

// ── Signierung vorbereiten (PIN einmal abfragen, solange noch nichts verändert wurde) ──

function commandExists(cmd) {
  return spawnSync('sh', ['-c', 'command -v "$1"', 'sh', cmd], { stdio: 'ignore' }).status === 0
}

// winsign liegt meist in ~/.local/bin, das in Nicht-Login-Shells nicht im PATH sein muss
const LOCAL_WINSIGN = join(homedir(), '.local', 'bin', 'winsign')
const SIGN_CMD = process.env.SIGN_CMD || (commandExists('winsign') || !existsSync(LOCAL_WINSIGN) ? 'winsign' : LOCAL_WINSIGN)
const TOKEN_MODULE = process.env.SAFENET_MODULE || '/usr/lib/libeToken.so'

function tokenPresent() {
  if (!existsSync(TOKEN_MODULE)) return false
  const result = spawnSync('pkcs11-tool', ['--module', TOKEN_MODULE, '--list-slots'], { encoding: 'utf8' })
  return result.status === 0 && /token label/i.test(result.stdout)
}

// Liest die PIN verdeckt von der Konsole (stty -echo). Nichts davon wird gespeichert.
function askPin(question) {
  const stty = mode => spawnSync('stty', [mode], { stdio: ['inherit', 'ignore', 'ignore'] })
  const rl = createInterface({ input: process.stdin, output: process.stdout })
  stty('-echo')
  return new Promise(resolve => {
    rl.question(question, answer => {
      stty('echo')
      process.stdout.write('\n')
      rl.close()
      resolve(answer)
    })
  })
}

let signPin = null
if (noSign) {
  console.log('▶ Signierung übersprungen (--no-sign).')
} else if (!commandExists(SIGN_CMD)) {
  console.warn(`⚠ "${SIGN_CMD}" nicht gefunden (svws-sign-linux). Der Installer wird NICHT signiert.`)
} else if (!tokenPresent()) {
  console.warn('⚠ SafeNet-Token nicht gefunden. Der Installer wird NICHT signiert.')
} else if (process.env.TOKEN_PIN) {
  signPin = process.env.TOKEN_PIN
  console.log('▶ SafeNet-Token gefunden, PIN aus TOKEN_PIN. Der Installer wird signiert.')
} else if (process.stdin.isTTY) {
  console.log('▶ SafeNet-Token gefunden. Der Installer wird signiert.')
  signPin = await askPin('  PIN für SafeNet eToken (leer = nicht signieren): ')
  if (!signPin) {
    signPin = null
    console.warn('⚠ Keine PIN eingegeben. Der Installer wird NICHT signiert.')
  }
} else {
  console.warn('⚠ Keine interaktive Konsole für die PIN-Abfrage. Der Installer wird NICHT signiert.')
}

const oldVersion = readVersion()

// ── 1. Version erhöhen (Commit + Tag, lokal) ────────────────────────────────

run(`npm version ${bump} -m "%s"`)
const version = readVersion()
console.log(`\n▶ Version ${oldVersion} → ${version} (Branch ${branch})\n`)

// ── 2. Bauen ─────────────────────────────────────────────────────────────────

function rollback(reason) {
  console.error(`\n✖ ${reason} – Versionserhöhung auf ${version} wird zurückgenommen.`)
  run(`git tag -d v${version}`)
  run('git reset --keep HEAD~1')
  fail(`Version steht wieder auf ${oldVersion}. Fehler beheben und \`npm run release ${bump}\` erneut ausführen.`)
}

try {
  run('npm run release:build')
} catch {
  rollback('Build fehlgeschlagen')
}

// ── 2b. Installer signieren (nur mit Token und PIN) ──────────────────────────

const installer = `release/SVWS-Tools-Setup-${version}.exe`
let signed = false
if (signPin) {
  console.log(`\n▶ Signiere ${installer}\n`)
  // Die PIN geht nur über die Umgebung an den Kindprozess. Ein erneuter Versuch erfolgt nicht,
  // damit ein Tippfehler den Token nicht sperrt.
  const result = spawnSync(SIGN_CMD, ['--token', 'safenet', installer, installer], {
    stdio: 'inherit',
    env: { ...process.env, TOKEN_PIN: signPin },
  })
  signPin = null
  if (result.status !== 0) rollback('Signierung fehlgeschlagen')
  signed = true
}

// ── 3. Commit und Tag pushen ─────────────────────────────────────────────────

try {
  run('git push --follow-tags')
} catch {
  fail(`Push fehlgeschlagen. Commit und Tag v${version} sind lokal vorhanden.\n  Nach Behebung: \`git push --follow-tags && npm run release:github\``)
}

// ── 4. GitHub-Release-Entwurf anlegen ────────────────────────────────────────

try {
  run('npm run release:github')
} catch {
  fail(`Anlegen des Release-Entwurfs fehlgeschlagen. Die Dateien liegen in release/.\n  Erneut versuchen mit: \`npm run release:github\``)
}

console.log(`\n✔ Release-Entwurf v${version} ist auf GitHub angelegt. Dort Release-Notes prüfen und veröffentlichen.`)
if (!signed) console.warn('⚠ Der Windows-Installer in diesem Release ist NICHT signiert.')
