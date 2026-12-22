import path from 'node:path'
import matter from 'gray-matter'
import type {HeadConfig, PageData, SiteConfig, TransformContext} from 'vitepress'
import {SITE_URL} from './feed'

const MAX_DESCRIPTION_LENGTH = 160
const CODE_AND_CONTAINERS = /^```[\s\S]*?^```|^:::[\s\S]*?^:::/gm
const NOT_PROSE = /^(#|\||!\[|<|>|[-*+] |\d+\. )/

const isProse = (line: string) => line.trim() !== '' && !NOT_PROSE.test(line.trim())

// The first paragraph of a page already summarizes it, so it doubles as the page's description
export function describeMarkdown(content: string) {
  const lines = content.replace(CODE_AND_CONTAINERS, '').split('\n')
  const start = lines.findIndex(isProse)

  if (start === -1) return

  const end = lines.findIndex((line, index) => index > start && !isProse(line))
  const text = lines
    .slice(start, end === -1 ? undefined : end)
    .join(' ')
    .replace(/!?\[([^\]]*)\]\([^)]*\)/g, '$1')
    .replace(/[*`]/g, '')
    .trim()

  return text.length > MAX_DESCRIPTION_LENGTH
    ? `${text.slice(0, text.lastIndexOf(' ', MAX_DESCRIPTION_LENGTH - 3))}...`
    : text
}

export function describePage(pageData: PageData, siteConfig: SiteConfig) {
  if (pageData.description) return

  const {content} = matter.read(path.join(siteConfig.srcDir, pageData.relativePath))
  pageData.description = describeMarkdown(content)
}

export function seoHead({pageData, title, description}: TransformContext): HeadConfig[] {
  const url = `${SITE_URL}/${pageData.relativePath.replace(/(index)?\.md$/, '')}`
  const date = pageData.frontmatter.date
  const head: HeadConfig[] = [
    // VitePress writes its own description tag without escaping it, and skips it when the page adds one
    ['meta', {name: 'description', content: description}],
    ['link', {rel: 'canonical', href: url}],
    ['meta', {property: 'og:url', content: url}],
    ['meta', {property: 'og:title', content: title}],
    ['meta', {property: 'og:description', content: description}],
    ['meta', {property: 'og:type', content: date ? 'article' : 'website'}],
    ['meta', {name: 'twitter:card', content: 'summary'}],
  ]

  if (date) {
    head.push(['meta', {property: 'article:published_time', content: new Date(date).toISOString()}])
  }

  if (pageData.relativePath === 'index.md') {
    const software = {
      '@context': 'https://schema.org',
      '@type': 'SoftwareSourceCode',
      name: 'Seam',
      description,
      url: SITE_URL,
      codeRepository: 'https://github.com/MiaGobble/Seam',
      programmingLanguage: 'Luau',
      runtimePlatform: 'Roblox',
      license: 'https://opensource.org/licenses/MIT',
      author: {'@type': 'Person', name: 'Mia Gobble', url: 'https://igottic.com'},
    }

    head.push(['script', {type: 'application/ld+json'}, JSON.stringify(software)])
  }

  return head
}
