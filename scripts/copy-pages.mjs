import { cpSync, readdirSync } from 'node:fs'
import { join } from 'node:path'

const root = new URL('..', import.meta.url).pathname
const dist = join(root, 'dist')
for (const name of readdirSync(dist)) {
  if (name === 'assets') {
    cpSync(join(dist, 'assets'), join(root, 'assets'), { recursive: true })
  } else {
    cpSync(join(dist, name), join(root, name), { recursive: true })
  }
}
console.log('Copied dist/ to the repository root for GitHub Pages.')
