import fs from 'node:fs'
import path from 'node:path'
import {fileURLToPath} from 'node:url'
import matter from 'gray-matter'
import type {DefaultTheme} from 'vitepress'

type Entry = {position: number; item: DefaultTheme.SidebarItem}

const ROOT = fileURLToPath(new URL('..', import.meta.url))
const RECENT_POST_COUNT = 5

const sortEntries = (entries: Entry[]) =>
  entries.sort((a, b) => a.position - b.position).map((entry) => entry.item)

// Folders are categories described by `_category_.json`, pages are ordered by `sidebar_position`
function readDocs(directory: string, link: string, ignoredFolder?: string): Entry[] {
  return fs.readdirSync(directory, {withFileTypes: true}).flatMap((entry): Entry[] => {
    const file = path.join(directory, entry.name)

    if (entry.name === ignoredFolder) return []

    if (entry.isDirectory()) {
      const category = JSON.parse(fs.readFileSync(path.join(file, '_category_.json'), 'utf8'))
      const items = sortEntries(readDocs(file, `${link}/${entry.name}`))

      return [{position: category.position, item: {text: category.label, collapsed: true, items}}]
    }

    if (!entry.name.endsWith('.md')) return []

    const {data, content} = matter.read(file)
    const heading = content.match(/^#\s+(.+)$/m)[1].trim()

    return [{position: data.sidebar_position, item: {text: heading, link: `${link}/${entry.name.slice(0, -3)}`}}]
  })
}

const DOCS = path.join(ROOT, 'docs')

// The API folder gets its own sidebar, so the tutorials sidebar leaves it out
export const tutorialsSidebar = () => sortEntries(readDocs(DOCS, '/docs', 'API'))
export const apiSidebar = () => sortEntries(readDocs(path.join(DOCS, 'API'), '/docs/API'))

export function blogSidebar(): DefaultTheme.SidebarItem[] {
  const directory = path.join(ROOT, 'blog')
  const posts = fs
    .readdirSync(directory)
    .filter((name) => name.endsWith('.md') && name !== 'index.md')
    .map((name) => ({name, data: matter.read(path.join(directory, name)).data}))
    .sort((a, b) => b.data.date - a.data.date)
    .slice(0, RECENT_POST_COUNT)

  return [
    {
      text: 'Recent posts',
      items: posts.map(({name, data}) => ({text: data.title, link: `/blog/${name.slice(0, -3)}`})),
    },
  ]
}
