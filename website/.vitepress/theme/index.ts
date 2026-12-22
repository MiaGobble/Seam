import DefaultTheme from 'vitepress/theme'
import type {Theme} from 'vitepress'
import Layout from './Layout.vue'
import HomePage from './components/HomePage.vue'
import BlogIndex from './components/BlogIndex.vue'
import ShowcaseClips from './components/ShowcaseClips.vue'
import './custom.css'

export default {
  extends: DefaultTheme,
  Layout,
  enhanceApp({app}) {
    app.component('HomePage', HomePage)
    app.component('BlogIndex', BlogIndex)
    app.component('ShowcaseClips', ShowcaseClips)
  },
} satisfies Theme
