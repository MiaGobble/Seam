<script setup lang="ts">
import DefaultTheme from 'vitepress/theme'
import BlogPostHeader from './components/BlogPostHeader.vue'
import SiteFooter from './components/SiteFooter.vue'
</script>

<template>
  <DefaultTheme.Layout>
    <template #doc-before>
      <BlogPostHeader />
    </template>

    <template #layout-bottom>
      <SiteFooter />
    </template>
  </DefaultTheme.Layout>
</template>
