<script setup lang="ts">
import {computed} from 'vue'
import {useRoute} from 'vitepress'
import {data as posts} from '../../../blog/posts.data'
import PostMeta from './PostMeta.vue'

const route = useRoute()
const post = computed(() => posts.find((candidate) => candidate.url === route.path))
</script>

<template>
  <header v-if="post" class="vp-doc">
    <h1>{{ post.title }}</h1>
    <PostMeta :post="post" />
  </header>
</template>
