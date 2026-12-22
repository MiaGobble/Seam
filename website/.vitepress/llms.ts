import fs from 'node:fs'
import path from 'node:path'
import matter from 'gray-matter'
import type {DefaultTheme, SiteConfig} from 'vitepress'
import {SITE_URL} from './feed'
import {describeMarkdown} from './seo'
import {apiSidebar, tutorialsSidebar} from './sidebar'

type Page = {title: string; link: string; description?: string; content: string}

const readText = (file: string) => fs.readFileSync(new URL(file, import.meta.url), 'utf8').trim()

// The rules live in their own file so the "Using Seam with AI" page can show the same text
const INTRO = `${readText('./llms-intro.md')}\n\n${readText('./seam-rules.md')}`

// Pages opt out with `llms: false`. Site-relative links become absolute, since these files are read outside the site.
function readPages(items: DefaultTheme.SidebarItem[], srcDir: string): Page[] {
  return items.flatMap(({text, link}) => {
    const {data, content} = matter.read(path.join(srcDir, `${link}.md`))

    if (data.llms === false) return []

    return [{
      title: text,
      link,
      description: data.description ?? describeMarkdown(content),
      content: content.trim().replaceAll('](/', `](${SITE_URL}/`),
    }]
  })
}

// Same order as the docs sidebar. The blog is left out because most posts use the pre-2.0 API.
function readSections(srcDir: string) {
  const tutorials = tutorialsSidebar()
  const sections = [
    {title: 'Docs', items: tutorials.filter((item) => item.link)},
    ...tutorials.filter((item) => item.items).map((category) => ({title: category.text, items: category.items})),
    ...apiSidebar().map((category) => ({title: `API: ${category.text}`, items: category.items})),
  ]

  return sections
    .map(({title, items}) => ({title, pages: readPages(items, srcDir)}))
    .filter(({pages}) => pages.length > 0)
}

export function buildLlms(config: SiteConfig) {
  const sections = readSections(config.srcDir)
  const pages = sections.flatMap((section) => section.pages)

  const index = sections.map(({title, pages}) => {
    const links = pages.map(({title, link, description}) => `- [${title}](${SITE_URL}${link}.md): ${description}`)
    return `## ${title}\n\n${links.join('\n')}`
  })

  const full = pages.map(({link, content}) => `Source: ${SITE_URL}${link}\n\n${content}`)

  fs.writeFileSync(path.join(config.outDir, 'llms.txt'), [INTRO, `Every page below in one file: ${SITE_URL}/llms-full.txt`, ...index].join('\n\n') + '\n')
  fs.writeFileSync(path.join(config.outDir, 'llms-full.txt'), [INTRO, ...full].join('\n\n---\n\n') + '\n')

  // A markdown copy of each page sits next to its HTML, which is where llms.txt links to
  for (const {link, content} of pages) {
    fs.writeFileSync(path.join(config.outDir, `${link}.md`), content + '\n')
  }
}
