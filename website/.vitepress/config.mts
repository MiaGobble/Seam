import {defineConfig} from 'vitepress'
import {apiMarkdown} from './apiMarkdown'
import {buildLlms} from './llms'
import {buildFeed, SITE_URL} from './feed'
import {describePage, seoHead} from './seo'
import {apiSidebar, blogSidebar, tutorialsSidebar} from './sidebar'

export default defineConfig({
  title: 'Seam',
  description: 'The next evolution of states and animation on Roblox',
  lang: 'en',
  cleanUrls: true,
  appearance: 'force-dark',
  srcExclude: ['README.md'],
  sitemap: {hostname: SITE_URL},

  head: [
    ['link', {rel: 'icon', href: '/img/favicon.ico'}],
    ['meta', {property: 'og:image', content: 'https://seam.igottic.com/img/seam.png'}],
    ['link', {rel: 'alternate', type: 'application/rss+xml', title: 'Seam Blog', href: '/blog/rss.xml'}],
    ['link', {rel: 'alternate', type: 'application/atom+xml', title: 'Seam Blog', href: '/blog/atom.xml'}],
    ['link', {rel: 'stylesheet', href: 'https://fonts.googleapis.com/css2?family=Roboto:wght@400;700;900&display=swap'}],
  ],

  markdown: {
    theme: 'dracula',
    config: (md) => {
      md.use(apiMarkdown)
    },
  },

  transformPageData(pageData, {siteConfig}) {
    describePage(pageData, siteConfig)

    // API pages get their own styling, and list every method in the page outline
    if (!pageData.relativePath.startsWith('docs/API/')) {
      return
    }

    pageData.frontmatter.pageClass = 'api-page'
    pageData.frontmatter.outline ??= [2, 4]
  },

  themeConfig: {
    logo: {src: '/img/seam.png', alt: 'Seam Logo'},
    siteTitle: false,

    nav: [
      {text: 'Tutorials', link: '/docs/getting-started', activeMatch: '^/docs/(?!API/)'},
      {text: 'API', link: '/docs/API/declarations/New', activeMatch: '^/docs/API/'},
      {text: 'Blog', link: '/blog/', activeMatch: '^/blog/'},
      {text: 'GitHub', link: 'https://github.com/MiaGobble/Seam/'},
    ],

    sidebar: {
      '/docs/API/': apiSidebar(),
      '/docs/': tutorialsSidebar(),
      '/blog/': blogSidebar(),
    },

    outline: [2, 3],

    editLink: {
      pattern: 'https://github.com/MiaGobble/Seam/tree/main/website/:path',
      text: 'Edit this page',
    },
  },

  transformHead: seoHead,
  async buildEnd(config) {
    await buildFeed(config)
    buildLlms(config)
  },
})
