// Drive headless Chrome over CDP (no npm dependencies, Node >= 22 WebSocket)
// and capture FixLoop app screens for the report.
// usage: node docs/report/shot.js steps.json
const fs = require('fs');

const CDP_HTTP = 'http://127.0.0.1:9223';
const stepsFile = process.argv[2];
const steps = JSON.parse(fs.readFileSync(stepsFile, 'utf8'));

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

async function targetWs() {
  for (let i = 0; i < 40; i++) {
    try {
      const res = await fetch(`${CDP_HTTP}/json/list`);
      const list = await res.json();
      const page = list.find((t) => t.type === 'page');
      if (page) return page.webSocketDebuggerUrl;
    } catch (_) {}
    await sleep(250);
  }
  throw new Error('no CDP page target');
}

class Cdp {
  constructor(ws) {
    this.ws = ws;
    this.id = 0;
    this.pending = new Map();
    ws.addEventListener('message', (ev) => {
      const msg = JSON.parse(ev.data);
      if (msg.id && this.pending.has(msg.id)) {
        const { resolve, reject } = this.pending.get(msg.id);
        this.pending.delete(msg.id);
        msg.error ? reject(new Error(JSON.stringify(msg.error))) : resolve(msg.result);
      }
    });
  }
  send(method, params = {}) {
    const id = ++this.id;
    this.ws.send(JSON.stringify({ id, method, params }));
    return new Promise((resolve, reject) => {
      this.pending.set(id, { resolve, reject });
      setTimeout(() => {
        if (this.pending.delete(id)) reject(new Error(`timeout: ${method}`));
      }, 45000);
    });
  }
  async eval(expression) {
    const r = await this.send('Runtime.evaluate', {
      expression,
      awaitPromise: true,
      returnByValue: true,
    });
    if (r.exceptionDetails) throw new Error(r.exceptionDetails.text);
    return r.result.value;
  }
}

const ENABLE_SEMANTICS = `(() => {
  const ph = document.querySelector('flt-semantics-placeholder');
  if (ph) { ph.click(); return 'clicked'; }
  return document.querySelector('flt-semantics-host') ? 'already' : 'missing';
})()`;

function findByLabel(label) {
  return `(() => {
    const nodes = [...document.querySelectorAll('[aria-label]')];
    const hit = nodes.find(n => n.getAttribute('aria-label') === ${JSON.stringify(label)})
      || nodes.find(n => (n.getAttribute('aria-label') || '').includes(${JSON.stringify(label)}));
    if (!hit) return 'not-found:' + nodes.map(n => n.getAttribute('aria-label')).join(' | ').slice(0, 400);
    hit.click();
    return 'clicked:' + hit.getAttribute('aria-label');
  })()`;
}

(async () => {
  const ws = new WebSocket(await targetWs());
  await new Promise((res, rej) => {
    ws.addEventListener('open', res);
    ws.addEventListener('error', rej);
  });
  const cdp = new Cdp(ws);
  await cdp.send('Page.enable');
  await cdp.send('Runtime.enable');

  for (const step of steps) {
    try {
      switch (step.action) {
        case 'viewport':
          await cdp.send('Emulation.setDeviceMetricsOverride', {
            width: step.w, height: step.h, deviceScaleFactor: step.scale || 2, mobile: true,
          });
          break;
        case 'color':
          await cdp.send('Emulation.setEmulatedMedia', {
            features: [{ name: 'prefers-color-scheme', value: step.value || 'light' }],
          });
          break;
        case 'goto':
          await cdp.send('Page.navigate', { url: step.url });
          break;
        case 'wait':
          await sleep(step.ms);
          break;
        case 'semantics':
          console.log('semantics:', await cdp.eval(ENABLE_SEMANTICS));
          break;
        case 'click':
          console.log('click ->', await cdp.eval(findByLabel(step.label)));
          break;
        case 'tap': {
          // physical tap at CSS coordinates through the input domain
          await cdp.send('Input.dispatchMouseEvent', { type: 'mousePressed', x: step.x, y: step.y, button: 'left', clickCount: 1 });
          await cdp.send('Input.dispatchMouseEvent', { type: 'mouseReleased', x: step.x, y: step.y, button: 'left', clickCount: 1 });
          break;
        }
        case 'fill': {
          const result = await cdp.eval(`(() => {
            const el = [...document.querySelectorAll('input,textarea')]
              .find(n => (n.getAttribute('aria-label') || '') === ${JSON.stringify(step.label)});
            if (!el) return 'no-field';
            el.focus();
            el.value = ${JSON.stringify(step.text)};
            el.dispatchEvent(new InputEvent('input', { bubbles: true, inputType: 'insertText', data: ${JSON.stringify(step.text)} }));
            el.dispatchEvent(new Event('change', { bubbles: true }));
            return 'filled:' + el.value;
          })()`);
          console.log('fill ->', result);
          break;
        }
        case 'type': {
          const chunk = 24;
          for (let i = 0; i < step.text.length; i += chunk) {
            await cdp.send('Input.insertText', { text: step.text.slice(i, i + chunk) });
            await sleep(40);
          }
          break;
        }
        case 'blur': {
          console.log('blur ->', await cdp.eval(`(() => { const a = document.activeElement; if (a && a.blur) a.blur(); return 'blurred'; })()`));
          break;
        }
        case 'keys': {
          // the first key press is consumed while the field takes focus
          await cdp.send('Input.dispatchKeyEvent', { type: 'keyDown', key: 'Backspace', windowsVirtualKeyCode: 8 });
          await cdp.send('Input.dispatchKeyEvent', { type: 'keyUp', key: 'Backspace', windowsVirtualKeyCode: 8 });
          for (const ch of step.text) {
            await cdp.send('Input.dispatchKeyEvent', { type: 'keyDown', key: ch, text: ch, unmodifiedText: ch });
            await cdp.send('Input.dispatchKeyEvent', { type: 'keyUp', key: ch });
            await sleep(55);
          }
          break;
        }
        case 'key': {
          const map = { Enter: 13, Tab: 9, Escape: 27 };
          const code = map[step.key] || 13;
          await cdp.send('Input.dispatchKeyEvent', { type: 'keyDown', windowsVirtualKeyCode: code, nativeVirtualKeyCode: code, key: step.key });
          await cdp.send('Input.dispatchKeyEvent', { type: 'keyUp', windowsVirtualKeyCode: code, nativeVirtualKeyCode: code, key: step.key });
          break;
        }
        case 'eval':
          console.log('eval ->', JSON.stringify(await cdp.eval(step.js)).slice(0, 500));
          break;
        case 'shot': {
          const shot = await cdp.send('Page.captureScreenshot', { format: 'png' });
          fs.writeFileSync(step.path, Buffer.from(shot.data, 'base64'));
          console.log('shot ->', step.path);
          break;
        }
        case 'log':
          console.log('--', step.text);
          break;
        default:
          throw new Error('unknown action ' + step.action);
      }
    } catch (err) {
      console.error(`step failed (${step.action}):`, err.message);
      process.exitCode = 1;
      break;
    }
  }
  ws.close();
})();
