import puppeteer from 'puppeteer-core'
import { createServer } from 'node:http'
import { readFile } from 'node:fs/promises'
import { once } from 'node:events'

const server = createServer(async ({ url }, res) => {
  if (url === '/') return res.end('<!doctype html><title>Web Audio</title>')
  const path =
    {
      '/web.js':
        '.build/checkouts/JavaScriptKit/Sources/JavaScriptKit/Runtime/index.mjs',
      '/suite.js': 'Tests/suite.js',
      '/processor.js': 'Tests/processor.js',
      '/integration.wasm': '.build/release/Integration.wasm',
    }[url] ??
    (/^\/[a-z_]+\.js$/.test(url) &&
      'node_modules/@bjorn3/browser_wasi_shim/dist' + url)
  try {
    if (!path) throw Error()
    const body = await readFile(path)
    res.setHeader(
      'Content-Type',
      path.endsWith('wasm') ? 'application/wasm' : 'text/javascript',
    )
    res.end(body)
  } catch {
    res.writeHead(404).end()
  }
})
server.listen(0, '127.0.0.1')
await once(server, 'listening')
try {
  for (const firefox of [false, true]) {
    const browser = await puppeteer.launch(
      firefox
        ? {
            browser: 'firefox',
            executablePath: process.env.FIREFOX,
            extraPrefsFirefox: {
              'media.cubeb.force_mock_context': true,
              'media.autoplay.default': 0,
            },
          }
        : {
            executablePath: process.env.CHROME,
            args: [
              '--autoplay-policy=no-user-gesture-required',
              ...(process.env.NO_SANDBOX ? ['--no-sandbox'] : []),
            ],
          },
    )
    try {
      console.log(await browser.version())
      const page = await browser.newPage()
      page.on('console', (msg) => console.log(msg.text()))
      await page.goto('http://127.0.0.1:' + server.address().port)
      const failures = await page.evaluate(async () =>
        (await import('/suite.js')).test(),
      )
      if (failures.length) {
        console.error(failures)
        process.exitCode = 1
      }
    } finally {
      await browser.close()
    }
  }
} finally {
  server.close()
}
