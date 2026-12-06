'use strict'

// Electron-Hülle für die SVWS-Tools (Windows-Installer, siehe docs/adr/adr002-electron-installer.md).
//
// Die gebündelten Tools (Ausgabe von `npm run build`) werden über einen lokalen HTTP-Server
// auf 127.0.0.1 unter /app/<name>/ ausgeliefert, also mit derselben Struktur wie auf dem
// SVWS-Server. Die relativen Links der Startseite (../konferenz, ../../admin, …) funktionieren
// dadurch unverändert. Alles außerhalb von /app/ (SVWS-Client, Admin, Open-API) wird auf den
// konfigurierten SVWS-Server umgeleitet und im Standardbrowser geöffnet.

const { app, BrowserWindow, Menu, ipcMain, session, shell } = require('electron')
const fs = require('node:fs')
const http = require('node:http')
const path = require('node:path')

const PREFERRED_PORT = 47831
const START_PATH = '/app/start/'
const SETUP_PATH = '/setup'
const CONFIG_JS_PATH = '/app/start/svws-tools-config.js'

const MIME = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'text/javascript; charset=utf-8',
  '.mjs': 'text/javascript; charset=utf-8',
  '.css': 'text/css; charset=utf-8',
  '.json': 'application/json; charset=utf-8',
  '.svg': 'image/svg+xml',
  '.png': 'image/png',
  '.jpg': 'image/jpeg',
  '.jpeg': 'image/jpeg',
  '.gif': 'image/gif',
  '.ico': 'image/x-icon',
  '.webp': 'image/webp',
  '.woff': 'font/woff',
  '.woff2': 'font/woff2',
  '.ttf': 'font/ttf',
  '.map': 'application/json; charset=utf-8',
  '.wasm': 'application/wasm',
  '.txt': 'text/plain; charset=utf-8',
}

let origin = ''
let mainWindow = null

// ── Konfiguration (Verbindungsdaten zum SVWS-Server) ─────────────────────────

function configFile() {
  return path.join(app.getPath('userData'), 'config.json')
}

// Vorgaben des IT-Dienstleisters: svws-tools.config.json neben der SVWS-Tools.exe im Installationsordner
// (bei einer Installation auf einem Netzlaufwerk gilt sie damit für alle Arbeitsplätze).
// Die Eingaben des Benutzers (config.json im Benutzerdatenordner) haben Vorrang.
function readJsonFile(file) {
  try {
    const config = JSON.parse(fs.readFileSync(file, 'utf8'))
    return {
      serverUrl: typeof config.serverUrl === 'string' ? config.serverUrl : '',
      schema: typeof config.schema === 'string' ? config.schema : '',
    }
  } catch {
    return { serverUrl: '', schema: '' }
  }
}

function readConfig() {
  const user = readJsonFile(configFile())
  if (user.serverUrl) return user
  const defaults = app.isPackaged
    ? readJsonFile(path.join(path.dirname(process.execPath), 'svws-tools.config.json'))
    : { serverUrl: '', schema: '' }
  return { serverUrl: defaults.serverUrl, schema: user.schema || defaults.schema }
}

// Gibt die bereinigte URL (ohne Pfad-Ende-Schrägstrich) zurück oder wirft einen Fehler mit Meldung für den Benutzer.
function normalizeServerUrl(input) {
  let url
  try {
    url = new URL(String(input ?? '').trim())
  } catch {
    throw new Error('Das ist keine gültige Adresse. Beispiel: https://svws.schule.de')
  }
  if (url.protocol !== 'http:' && url.protocol !== 'https:') {
    throw new Error('Die Adresse muss mit http:// oder https:// beginnen.')
  }
  url.search = ''
  url.hash = ''
  return url.href.replace(/\/+$/, '')
}

// Das Schema ist optional (leer = kein Default). Es wird in Pfade der API eingesetzt, daher nur unkritische Zeichen.
function normalizeSchema(input) {
  const schema = String(input ?? '').trim()
  if (schema && !/^[A-Za-z0-9_.-]+$/.test(schema)) {
    throw new Error('Das Schema darf nur Buchstaben, Ziffern sowie _ . - enthalten.')
  }
  return schema
}

function saveConfig(input) {
  const config = { serverUrl: normalizeServerUrl(input?.serverUrl), schema: normalizeSchema(input?.schema) }
  fs.mkdirSync(path.dirname(configFile()), { recursive: true })
  fs.writeFileSync(configFile(), JSON.stringify(config, null, 2) + '\n', 'utf8')
  return config
}

// ── Lokaler Server ───────────────────────────────────────────────────────────

function toolsRoot() {
  return app.isPackaged
    ? path.join(process.resourcesPath, 'svws-tools')
    : path.join(__dirname, '..', 'build', 'svws-tools')
}

function send(res, status, headers, body) {
  res.writeHead(status, { 'Cache-Control': 'no-cache', ...headers })
  res.end(body)
}

function redirect(res, location) {
  send(res, 302, { Location: location }, '')
}

function serveFile(res, file) {
  fs.readFile(file, (error, data) => {
    if (error) return send(res, 404, { 'Content-Type': 'text/plain; charset=utf-8' }, 'Nicht gefunden')
    send(res, 200, { 'Content-Type': MIME[path.extname(file).toLowerCase()] ?? 'application/octet-stream' }, data)
  })
}

function handleRequest(req, res) {
  let pathname
  try {
    pathname = decodeURIComponent(new URL(req.url, 'http://localhost').pathname)
  } catch {
    return send(res, 400, {}, 'Ungültige Anfrage')
  }

  if (pathname === SETUP_PATH) return serveFile(res, path.join(__dirname, 'setup.html'))

  // Gemeinsame Konfiguration für die Tools: setzt die Server-Adresse als Vorbelegung (siehe ADR 002)
  if (pathname === CONFIG_JS_PATH) {
    const { serverUrl, schema } = readConfig()
    const body = `window.SVWS_TOOLS_CONFIG = ${JSON.stringify({ serverUrl, schema })};\n`
    return send(res, 200, { 'Content-Type': MIME['.js'] }, body)
  }

  if (pathname.startsWith('/app/')) {
    const root = path.resolve(toolsRoot())
    let file = path.resolve(root, '.' + pathname.slice('/app'.length))
    if (file !== root && !file.startsWith(root + path.sep)) return send(res, 403, {}, 'Verboten')
    try {
      if (fs.statSync(file).isDirectory()) {
        if (!pathname.endsWith('/')) return redirect(res, pathname + '/')
        file = path.join(file, 'index.html')
      }
    } catch {
      return send(res, 404, { 'Content-Type': 'text/plain; charset=utf-8' }, 'Nicht gefunden')
    }
    return serveFile(res, file)
  }

  // Die Laufbahnplanung lädt /Impressum.md und /Datenschutz.md absolut vom Server-Wurzelpfad. Eine Weiterleitung
  // zum SVWS-Server würde dort an CORS scheitern und die App bliebe weiß. Ein lokales 404 behandelt sie sauber.
  if (pathname === '/Impressum.md' || pathname === '/Datenschutz.md') {
    return send(res, 404, { 'Content-Type': 'text/plain; charset=utf-8' }, 'Nicht gefunden')
  }

  // Alles andere gehört zum SVWS-Server (/, /admin, /debug, …)
  const { serverUrl } = readConfig()
  if (!serverUrl) return redirect(res, SETUP_PATH)
  const target = pathname === '/' ? '/' : pathname
  return redirect(res, serverUrl + target)
}

// Feste Portnummer, damit die Browser-Daten der Tools (z. B. Darstellung hell/dunkel) beim nächsten Start erhalten bleiben.
// Ist der Port belegt, wird ein freier genommen.
function startServer() {
  return new Promise((resolve, reject) => {
    const server = http.createServer(handleRequest)
    const listen = port => {
      server.once('error', error => {
        if (error.code === 'EADDRINUSE' && port !== 0) listen(0)
        else reject(error)
      })
      server.listen(port, '127.0.0.1', () => resolve(server.address().port))
    }
    listen(PREFERRED_PORT)
  })
}

// ── IPC (nur für Seiten dieser App) ──────────────────────────────────────────

function isOwnSender(event) {
  return typeof event.senderFrame?.url === 'string' && event.senderFrame.url.startsWith(origin + '/')
}

ipcMain.handle('config:get', event => {
  if (!isOwnSender(event)) throw new Error('Nicht erlaubt')
  return readConfig()
})

ipcMain.handle('config:save', (event, input) => {
  if (!isOwnSender(event)) throw new Error('Nicht erlaubt')
  try {
    return { ok: true, config: saveConfig(input) }
  } catch (error) {
    return { ok: false, error: error.message }
  }
})

ipcMain.handle('app:start', event => {
  if (!isOwnSender(event)) throw new Error('Nicht erlaubt')
  mainWindow?.loadURL(origin + START_PATH)
})

// ── Fenster ──────────────────────────────────────────────────────────────────

function fixCorsHeaders(details, callback) {
  const requestOrigin = details.requestHeaders?.['Origin'] ?? details.requestHeaders?.['origin']
  const headers = { ...details.responseHeaders }

  // Der SVWS-Server sendet credentials:true + allow-origin:* — laut CORS-Spec ungültig.
  // Im Electron-Main-Process ersetzen wir den Wildcard durch die tatsächliche Origin,
  // damit der Renderer die Antwort akzeptiert.
  if (requestOrigin) {
    for (const key of Object.keys(headers)) {
      if (key.toLowerCase().startsWith('access-control-allow-')) delete headers[key]
    }
    headers['access-control-allow-origin'] = [requestOrigin]
    headers['access-control-allow-credentials'] = ['true']
  }

  callback({ responseHeaders: headers })
}

function isLocal(url) {
  return url === origin || url.startsWith(origin + '/')
}

function openExternal(url) {
  // Nur Web-Adressen an das Betriebssystem übergeben
  if (/^https?:\/\//i.test(url)) shell.openExternal(url)
}

function createWindow() {
  mainWindow = new BrowserWindow({
    width: 1400,
    height: 900,
    icon: path.join(__dirname, 'icon.png'),
    webPreferences: {
      nodeIntegration: false,
      contextIsolation: true,
      preload: path.join(__dirname, 'preload.cjs'),
    },
  })
  const win = mainWindow
  win.on('closed', () => { mainWindow = null })

  win.webContents.on('before-input-event', (event, input) => {
    if (!input.control || input.type !== 'keyDown') return
    if (input.key === '+') {
      event.preventDefault()
      win.webContents.setZoomLevel(win.webContents.getZoomLevel() + 1)
    } else if (input.key === '-') {
      event.preventDefault()
      win.webContents.setZoomLevel(win.webContents.getZoomLevel() - 1)
    } else if (input.key === '0') {
      event.preventDefault()
      win.webContents.setZoomLevel(0)
    }
  })

  // Der SVWS-Server (Client, Admin, Open-API) und externe Seiten öffnen im Standardbrowser,
  // damit das App-Fenster immer bei den Tools bleibt.
  const leaveApp = (event, url) => {
    if (!isLocal(url)) {
      event.preventDefault()
      openExternal(url)
    }
  }
  win.webContents.on('will-navigate', leaveApp)
  win.webContents.on('will-redirect', leaveApp)
  win.webContents.setWindowOpenHandler(({ url }) => {
    if (isLocal(url)) {
      win.loadURL(url)
    } else {
      openExternal(url)
    }
    return { action: 'deny' }
  })

  win.maximize()
  win.loadURL(origin + (readConfig().serverUrl ? START_PATH : SETUP_PATH))
}

function buildMenu() {
  const zoom = delta => (_, win) => win?.webContents.setZoomLevel(delta === 0 ? 0 : win.webContents.getZoomLevel() + delta)
  Menu.setApplicationMenu(Menu.buildFromTemplate([
    {
      label: 'Datei',
      submenu: [
        { label: 'Startseite', click: () => mainWindow?.loadURL(origin + START_PATH) },
        { label: 'SVWS-Server einstellen …', click: () => mainWindow?.loadURL(origin + SETUP_PATH) },
        { type: 'separator' },
        { label: 'Beenden', accelerator: 'CmdOrCtrl+Q', click: () => app.quit() },
      ],
    },
    {
      label: 'Ansicht',
      submenu: [
        { role: 'reload' },
        { role: 'forceReload' },
        { type: 'separator' },
        { label: 'Vergrößern (Strg++)', click: zoom(1) },
        { label: 'Verkleinern (Strg+-)', click: zoom(-1) },
        { label: 'Normale Größe (Strg+0)', click: zoom(0) },
        { type: 'separator' },
        { role: 'togglefullscreen' },
      ],
    },
  ]))
}

// Selbstsignierte Zertifikate des SVWS-Servers akzeptieren
app.on('certificate-error', (event, _webContents, _url, _error, _certificate, callback) => {
  event.preventDefault()
  callback(true)
})

// Nur eine Instanz: Der feste Port und die Konfigurationsdatei gehören zu genau einer App.
if (!app.requestSingleInstanceLock()) {
  app.quit()
} else {
  app.on('second-instance', () => {
    if (!mainWindow) return
    if (mainWindow.isMinimized()) mainWindow.restore()
    mainWindow.focus()
  })

  app.whenReady().then(async () => {
    origin = `http://127.0.0.1:${await startServer()}`
    session.defaultSession.webRequest.onHeadersReceived(fixCorsHeaders)
    buildMenu()
    createWindow()

    app.on('activate', () => {
      if (BrowserWindow.getAllWindows().length === 0) createWindow()
    })
  })

  app.on('window-all-closed', () => {
    if (process.platform !== 'darwin') app.quit()
  })
}
