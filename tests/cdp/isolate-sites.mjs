// `--isolate-sites`: no page process holds cookies or storage of another site, and going to another site takes a new one.
// node tests/cdp/isolate-sites.mjs [path/to/blood-browser]
// With LOOSE=1 it runs without the flag and shows what a page process holds then.
import { spawn } from 'node:child_process'
import { createServer } from 'node:http'
import { mkdtempSync, readFileSync, openSync, readSync, closeSync, readdirSync, rmSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { join } from 'node:path'

const BIN = process.argv[2] ?? join(import.meta.dirname, '../../dist/blood-browser')
const LOOSE = process.env.LOOSE === '1'
const wait = ms => new Promise(r => setTimeout(r, ms))
let failures = 0
const check = (name, ok, extra = '') => { console.log(`${ok ? 'ok  ' : 'FAIL'} ${name}${ok || extra === '' ? '' : `: ${typeof extra === 'string' ? extra : JSON.stringify(extra)}`}`); if (!ok) failures++ }

const seen = []
const server = createServer((q, s) => {
  let body = ''
  q.on('data', d => body += d)
  q.on('end', () => {
    const host = q.headers.host.split(':')[0], u = new URL(q.url, `http://${q.headers.host}`), port = server.address().port
    seen.push({ host, path: u.pathname, cookie: q.headers.cookie ?? '', referer: q.headers.referer ?? '', method: q.method, body, type: q.headers['content-type'] ?? '' })
    const html = (text, headers = {}) => { s.writeHead(200, { 'content-type': 'text/html', ...headers }); s.end(`<!doctype html><title>${host}${u.pathname}</title>${text}`) }
    if (u.pathname === '/login') return html('in', { 'set-cookie': `id=SECRET-${host.replaceAll('.', '-')}-COOKIE; Max-Age=9999; HttpOnly` })
    if (u.pathname === '/hop') { s.writeHead(302, { location: `http://b.test:${port}/hopped`, 'set-cookie': 'hop=1' }); return s.end() }
    if (u.pathname === '/there') { s.writeHead(302, { location: `http://b.test:${port}/back`, 'set-cookie': 'there=1' }); return s.end() }
    if (u.pathname === '/back') { s.writeHead(302, { location: `http://a.test:${port}/returned` }); return s.end() }
    if (u.pathname === '/file') { s.writeHead(200, { 'content-type': 'application/octet-stream', 'content-disposition': 'attachment; filename=x.bin' }); return s.end('file') }
    html(`<p>${host}</p>`)
  })
})
await new Promise(r => server.listen(0, '127.0.0.1', r))
const port = server.address().port
const at = (host, path) => `http://${host}:${port}${path}`

const profile = mkdtempSync(join(tmpdir(), 'isolate-'))
const args = ['--remote-debugging-pipe', '--no-startup-window', `--user-data-dir=${profile}`, '--host-resolver-rules=MAP *.test 127.0.0.1', LOOSE ? '--process-per-page' : '--isolate-sites']
const child = spawn(BIN, args, { stdio: ['ignore', 'ignore', 'inherit', 'pipe', 'pipe'], env: { ...process.env, http_proxy: '', https_proxy: '', HTTP_PROXY: '', HTTPS_PROXY: '' } })
let n = 0, rest = Buffer.alloc(0)
const asks = new Map(), events = []
child.stdio[4].on('data', d => {
  rest = Buffer.concat([rest, d])
  for (let i; (i = rest.indexOf(0)) >= 0; rest = rest.subarray(i + 1)) {
    const m = JSON.parse(rest.subarray(0, i))
    if (m.id) { asks.get(m.id)?.(m); asks.delete(m.id) } else events.push(m)
  }
})
const send = (method, params = {}, sessionId) => new Promise((done, fail) => {
  const id = ++n
  const t = setTimeout(() => fail(new Error(`no answer to ${method}`)), 15000)
  asks.set(id, m => { clearTimeout(t); done(m.error ? { error: m.error } : m.result) })
  child.stdio[3].write(JSON.stringify({ id, method, params, ...(sessionId ? { sessionId } : {}) }) + '\0')
})
const until = async (f, ms = 8000) => { for (const end = Date.now() + ms; Date.now() < end; await wait(10)) { const x = f(); if (x) return x } }

await send('Target.setDiscoverTargets', { discover: true })
const attach = async target => {
  const { sessionId } = await send('Target.attachToTarget', { targetId: target, flatten: true })
  await send('Page.enable', {}, sessionId); await send('Network.enable', {}, sessionId)
  return { target, session: sessionId }
}
const open = async (more = {}) => attach((await send('Target.createTarget', { url: 'about:blank', ...more })).targetId)
const js = async (p, expression) => (await send('Runtime.evaluate', { expression, returnByValue: true, awaitPromise: true }, p.session)).result?.value
// Runs `f` in the page with `args`.
const run = async (p, f, ...args) => {
  const { result } = await send('Runtime.evaluate', { expression: 'globalThis' }, p.session)
  return send('Runtime.callFunctionOn', { objectId: result.objectId, functionDeclaration: String(f), arguments: args.map(value => ({ value })) }, p.session)
}
const leave = (p, url) => run(p, u => { location.href = u }, url)
const loaded = p => until(() => events.find(e => e.sessionId === p.session && e.method === 'Page.loadEventFired'))
const go = async (p, url) => { events.length = 0; const r = await send('Page.navigate', { url }, p.session); if (!r.errorText && !r.error) await loaded(p); return r }
const next = p => until(() => events.find(e => e.method === 'Target.targetCreated' && e.params.targetInfo.replaces === p.target))
const follow = async p => {
  const e = await next(p)
  if (!e) return null
  const q = await attach(e.params.targetInfo.targetId)
  await send('Runtime.runIfWaitingForDebugger', {}, q.session)
  await loaded(q)
  return q
}

// Which processes hold `text` in memory, by their number.
const pages = () => readdirSync('/proc').filter(p => /^\d+$/.test(p) && (() => { try { return readFileSync(`/proc/${p}/stat`, 'utf8').split(') ')[1].split(' ')[1] === String(child.pid) } catch { return false } })())
const holds = (pid, text) => {
  const fd = openSync(`/proc/${pid}/mem`, 'r'), want = Buffer.from(text)
  try {
    for (const line of readFileSync(`/proc/${pid}/maps`, 'utf8').split('\n')) {
      const m = /^([0-9a-f]+)-([0-9a-f]+) rw/.exec(line)
      if (!m) continue
      const size = Number(BigInt(`0x${m[2]}`) - BigInt(`0x${m[1]}`))
      for (let o = 0; o < size; o += 1 << 24) {
        const b = Buffer.alloc(Math.min((1 << 24) + 64, size - o))
        try { if (b.subarray(0, readSync(fd, b, 0, b.length, BigInt(`0x${m[1]}`) + BigInt(o))).includes(want)) return true } catch {}
      }
    }
  } finally { closeSync(fd) }
  return false
}

try {
  const a = await open()
  await go(a, at('a.test', '/login'))
  await js(a, `localStorage.k='SECRET-a-STORE';sessionStorage.s='tab-a'`)
  const b = await open()
  await go(b, at('b.test', '/login'))
  await js(b, `localStorage.k='SECRET-b-STORE'`)
  // Another process of the first site, started when both have cookies.
  const c = await open()
  await go(c, at('www.a.test', '/again'))
  await go(c, at('a.test', '/again'))
  check('a site has its cookies in every process', seen.findLast(x => x.host === 'a.test').cookie.includes('SECRET-a-test-COOKIE'), seen.at(-1))
  check('and its storage', await js(c, 'localStorage.k') === 'SECRET-a-STORE')
  await wait(300)
  if (process.platform === 'linux') {
    const all = pages()
    // The words in the test are never in one process together, unless a page process knows two sites.
    const both = all.filter(p => holds(p, 'SECRET-a-test-COOKIE') && holds(p, 'SECRET-b-test-COOKIE'))
    const stores = all.filter(p => holds(p, 'SECRET-a-STORE') && holds(p, 'SECRET-b-STORE'))
    check(`no page process of ${all.length} holds cookies of two sites`, !both.length, both)
    check('nor storage of two sites', !stores.length, stores)
  }
  if (!LOOSE) {
    // The client goes elsewhere.
    const r = await go(a, at('b.test', '/typed'))
    check('Page.navigate says another process is needed', r.otherSite === true, r)
    check('and asks for nothing', !seen.some(x => x.path === '/typed'))
    const a2 = await open({ replaces: a.target })
    await go(a2, at('b.test', '/typed'))
    check('the new one has the cookies of its site', seen.at(-1).path === '/typed' && seen.at(-1).cookie.includes('SECRET-b-test-COOKIE'), seen.at(-1))
    check('and not the sessionStorage of the other', await js(a2, 'sessionStorage.s') === undefined)
    // Back at the first site, in the same tab.
    const a3 = await open({ replaces: a2.target })
    await go(a3, at('a.test', '/home'))
    check('sessionStorage follows the tab', await js(a3, 'sessionStorage.s') === 'tab-a')
    const direct = await open({ replaces: a3.target, url: at('a.test', '/direct') })
    await until(() => seen.some(x => x.path === '/direct'))
    await wait(300)
    check('also when the target is made with its address', await js(direct, 'sessionStorage.s') === 'tab-a')
    // The page goes elsewhere.
    events.length = 0
    await leave(a3, at('b.test', '/linked'))
    const a4 = await follow(a3)
    check('a page that leaves gets a new process', a4 && await js(a4, 'location.href') === at('b.test', '/linked'))
    check('with its referrer', seen.at(-1).referer === at('a.test', '/'), seen.at(-1))
    events.length = 0
    await run(a4, u => { const f = document.createElement('form'); f.method = 'post'; f.action = u; f.innerHTML = '<input name=x value=yes>'; document.documentElement.append(f); f.submit() }, at('a.test', '/form'))
    const a5 = await follow(a4)
    check('a form is sent once, whole', a5 && seen.filter(x => x.path === '/form').length === 1 && seen.at(-1).method === 'POST' && seen.at(-1).body === 'x=yes' && seen.at(-1).type.startsWith('application/x-www-form'), seen.at(-1))
    // A server sends it elsewhere.
    events.length = 0
    const hop = send('Page.navigate', { url: at('a.test', '/hop') }, a5.session)
    const a6 = await follow(a5)
    check('a redirect changes the process', a6 && await js(a6, 'location.href') === at('b.test', '/hopped'), await hop)
    check('asking the first site once', seen.filter(x => x.path === '/hop').length === 1)
    const d = await open()
    await go(d, at('a.test', '/seen'))
    check('and keeping its cookie', seen.at(-1).cookie.includes('hop=1'), seen.at(-1))
    // There and back, as when signing in with another site.
    events.length = 0
    send('Page.navigate', { url: at('a.test', '/there') }, d.session)
    const d2 = await next(d), f2 = d2 && await attach(d2.params.targetInfo.targetId)
    await send('Runtime.runIfWaitingForDebugger', {}, f2.session)
    const f3 = await follow(f2)
    check('there and back again', f3 && await js(f3, 'location.href') === at('a.test', '/returned') && seen.at(-1).cookie.includes('there=1'), seen.at(-1))
    // A popup that nobody holds, and one that is held.
    events.length = 0
    await run(f3, u => { window.open(u, '', 'noopener') }, at('b.test', '/popup'))
    await until(() => seen.some(x => x.path === '/popup'))
    check('a popup on its own has its cookies', seen.findLast(x => x.path === '/popup')?.cookie.includes('SECRET-b-test-COOKIE'), seen.at(-1))
    await run(f3, u => { window.w = window.open(u, '', 'popup,width=300') }, at('b.test', '/held'))
    await until(() => seen.some(x => x.path === '/held'))
    check('one its opener holds has none', seen.findLast(x => x.path === '/held')?.cookie === '', seen.at(-1))
    // A frame.
    await run(f3, u => { const f = document.createElement('iframe'); f.src = u; document.documentElement.append(f) }, at('b.test', '/frame'))
    await until(() => seen.some(x => x.path === '/frame'))
    check('nor a frame of another site', seen.findLast(x => x.path === '/frame')?.cookie === '', seen.at(-1))
    // A file.
    await send('Browser.setDownloadBehavior', { behavior: 'allow', downloadPath: profile, eventsEnabled: true })
    events.length = 0
    await leave(f3, at('b.test', '/file'))
    const e = await next(f3), g = await attach(e.params.targetInfo.targetId)
    await send('Runtime.runIfWaitingForDebugger', {}, g.session)
    check('a file from another site arrives', await until(() => events.find(x => x.method === 'Browser.downloadProgress' && x.params.state === 'completed')))
    check('and the page is still there', await js(f3, 'location.href') === at('a.test', '/returned'))
    const list = (await send('Storage.getCookies')).cookies
    check('the browser knows them all', ['SECRET-a-test-COOKIE', 'SECRET-b-test-COOKIE'].every(v => list.some(x => x.value === v)), list)
    // What it costs.
    const times = []
    for (let k = 0; k < 8; k++) { const t = performance.now(); const p = await open(); times.push(performance.now() - t); await send('Target.closeTarget', { targetId: p.target }) }
    console.log(`a new process: ${times.sort((x, y) => x - y)[4].toFixed(0)} ms`)
  }
} catch (e) { check('ran to the end', false, e.stack) } finally {
  child.kill(); server.close(); await wait(200)
  rmSync(profile, { recursive: true, force: true })
}
process.exit(failures ? 1 : 0)
