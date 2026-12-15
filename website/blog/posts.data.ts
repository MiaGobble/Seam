import fs from 'node:fs'
import {parse} from 'yaml'
import {createContentLoader} from 'vitepress'

export type Author = {name: string; title: string; url: string; image_url: string}

export type Post = {
  url: string
  title: string
  date: string
  readingTime: number
  authors: Author[]
  tags: string[]
  excerpt: string
}

declare const data: Post[]
export {data}

const WORDS_PER_MINUTE = 200

const pages = createContentLoader('blog/*.md', {excerpt: '<!-- truncate -->', includeSrc: true})
const readYaml = (name: string) => parse(fs.readFileSync(new URL(name, import.meta.url), 'utf8'))

export default {
  watch: ['./*.md', './authors.yml', './tags.yml'],

  async load(): Promise<Post[]> {
    const authors = readYaml('./authors.yml')
    const tags = readYaml('./tags.yml')

    return (await pages.load())
      .filter((page) => page.frontmatter.date)
      .map((page) => ({
        url: page.url,
        title: page.frontmatter.title,
        date: new Date(page.frontmatter.date).toISOString(),
        readingTime: Math.ceil(page.src.split(/\s+/).length / WORDS_PER_MINUTE),
        authors: [page.frontmatter.authors].flat().map((key) => authors[key]),
        tags: page.frontmatter.tags.map((key) => tags[key]?.label ?? key),
        excerpt: page.excerpt,
      }))
      .sort((a, b) => b.date.localeCompare(a.date))
  },
}
