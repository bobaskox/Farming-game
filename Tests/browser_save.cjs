'use strict';

const {setTimeout: delay} = require('node:timers/promises');

// Playwright 1.58.2 waitForFunction can accept the Promise itself as truthy.
// Poll from Node and explicitly await each committed IndexedDB snapshot.
async function waitForSave(page, filename, backup = true, timeout = 45000, interval = 500) {
  const started = Date.now();
  const names = backup ? [filename, filename + '.bak'] : [filename];
  let sizes;
  let attempts = 0;
  let timer;
  const deadline = new Promise((_, reject) => {
    timer = setTimeout(() => reject(new Error(
      'Browser save timeout for ' + filename + ' after ' + attempts +
      ' checks, last committed sizes: ' + JSON.stringify(sizes)
    )), timeout);
  });
  try {
    for (;;) {
      attempts++;
      sizes = await Promise.race([deadline, page.evaluate(async files => {
        const databases = await indexedDB.databases();
        if (!databases.some(db => db.name === '/userfs')) return [];
        const db = await new Promise((resolve, reject) => {
          const req = indexedDB.open('/userfs');
          req.onsuccess = () => resolve(req.result);
          req.onerror = () => reject(req.error);
          req.onupgradeneeded = () => req.transaction.abort();
        });
        try {
          if (!db.objectStoreNames.contains('FILE_DATA')) return [];
          return await new Promise((resolve, reject) => {
            const tx = db.transaction('FILE_DATA', 'readonly');
            const store = tx.objectStore('FILE_DATA');
            const requests = files.map(file => store.get('/userfs/godot/app_userdata/Farming Game/' + file));
            tx.onabort = () => reject(tx.error || new Error('Save read aborted'));
            tx.oncomplete = () => resolve(requests.map(req => req.result?.contents?.byteLength || 0));
          });
        } finally { db.close(); }
      }, names)]);
      if (sizes.length === names.length && sizes.every(size => size > 0)) {
        console.log('Committed', filename, 'bytes', sizes, 'checks', attempts, 'ms', Date.now() - started);
        return;
      }
      await Promise.race([deadline, delay(interval)]);
    }
  } finally { clearTimeout(timer); }
}

module.exports = waitForSave;

if (require.main === module) {
  const assert = require('node:assert/strict');
  (async () => {
    const states = [[], [123, 0], [0, 123], [123, 124]];
    await waitForSave({evaluate: async () => states.shift()}, 'fixture', true, 2000, 1);
    assert.equal(states.length, 0);
    await assert.rejects(waitForSave({evaluate: async () => [123, 0]}, 'fixture', true, 50, 5), /save timeout/);
    await assert.rejects(waitForSave({evaluate: async () => { throw Error('Read failed'); }}, 'fixture'), /Read failed/);
    console.log('Browser save polling regression PASS');
  })().catch(error => { console.error(error); process.exitCode = 1; });
}
