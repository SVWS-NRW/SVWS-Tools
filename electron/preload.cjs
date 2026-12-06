'use strict'

const { contextBridge, ipcRenderer } = require('electron')

// Schmale Schnittstelle für die Einrichtungsseite. Der Hauptprozess prüft zusätzlich, dass der Aufruf von einer Seite dieser App kommt.
contextBridge.exposeInMainWorld('svwsTools', {
  getConfig: () => ipcRenderer.invoke('config:get'),
  saveConfig: config => ipcRenderer.invoke('config:save', config),
  openStart: () => ipcRenderer.invoke('app:start'),
})
