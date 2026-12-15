<script setup lang="ts">
import {data as posts} from '../../../blog/posts.data'
import PostMeta from './PostMeta.vue'
</script>

<template>
  <article v-for="post in posts" :key="post.url" class="post">
    <h2><a :href="post.url">{{ post.title }}</a></h2>
    <PostMeta :post="post" />
    <div v-html="post.excerpt" />
    <a :href="post.url" class="read-more">Read more</a>
  </article>
</template>

<style scoped>
.post {
  margin-bottom: 3rem;
}

.read-more {
  font-weight: 700;
}
</style>
