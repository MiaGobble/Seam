import {defineConfig} from 'vitepress'
import {buildFeed} from './feed'
import {blogSidebar, docsSidebar} from './sidebar'

export default defineConfig({
  title: 'Seam',
  description: 'The next evolution of states and animation on Roblox',
  lang: 'en',
  cleanUrls: true,
  appearance: 'force-dark',
  srcExclude: ['README.md'],

  head: [
    ['link', {rel: 'icon', href: '/img/favicon.ico'}],
    ['meta', {property: 'og:image', content: 'https://seam.igottic.com/img/seam.png'}],
    ['link', {rel: 'alternate', type: 'application/rss+xml', title: 'Seam Blog', href: '/blog/rss.xml'}],
    ['link', {rel: 'alternate', type: 'application/atom+xml', title: 'Seam Blog', href: '/blog/atom.xml'}],
    ['link', {rel: 'stylesheet', href: 'https://fonts.googleapis.com/css2?family=Roboto:wght@400;700;900&display=swap'}],
  ],

  markdown: {
    theme: 'dracula',
  },

  themeConfig: {
    logo: {src: '/img/seam.png', alt: 'Seam Logo'},
    siteTitle: false,

    nav: [
      {text: 'API', link: '/docs/getting-started', activeMatch: '^/docs/'},
      {text: 'Blog', link: '/blog/', activeMatch: '^/blog/'},
      {text: 'GitHub', link: 'https://github.com/MiaGobble/Seam/'},
    ],

    sidebar: {
      '/docs/': docsSidebar(),
      '/blog/': blogSidebar(),
    },

    outline: [2, 3],

    editLink: {
      pattern: 'https://github.com/MiaGobble/Seam/tree/main/website/:path',
      text: 'Edit this page',
    },
  },

  buildEnd: buildFeed,
})
