import fs from 'node:fs'
import path from 'node:path'
import {Feed} from 'feed'
import {createContentLoader, type SiteConfig} from 'vitepress'

export const SITE_URL = 'https://seam.igottic.com'

export async function buildFeed(config: SiteConfig) {
  const feed = new Feed({
    title: 'Seam Blog',
    description: 'Seam Blog',
    id: `${SITE_URL}/blog`,
    link: `${SITE_URL}/blog`,
    favicon: `${SITE_URL}/img/favicon.ico`,
    copyright: `Copyright © ${new Date().getFullYear()} Seam. Made by Mia Gobble.`,
  })

  const pages = await createContentLoader('blog/*.md', {render: true}).load()

  for (const page of pages) {
    if (!page.frontmatter.date) continue

    feed.addItem({
      title: page.frontmatter.title,
      id: `${SITE_URL}${page.url}`,
      link: `${SITE_URL}${page.url}`,
      date: new Date(page.frontmatter.date),
      content: page.html,
    })
  }

  fs.writeFileSync(path.join(config.outDir, 'blog/rss.xml'), feed.rss2())
  fs.writeFileSync(path.join(config.outDir, 'blog/atom.xml'), feed.atom1())
}
