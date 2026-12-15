<script setup lang="ts">
import type {Post} from '../../../blog/posts.data'

defineProps<{post: Post}>()

const formatDate = (date: string) =>
  new Date(date).toLocaleDateString('en-US', {year: 'numeric', month: 'long', day: 'numeric', timeZone: 'UTC'})
</script>

<template>
  <div class="meta">
    <p class="date">{{ formatDate(post.date) }} · {{ post.readingTime }} min read</p>

    <a v-for="author in post.authors" :key="author.name" :href="author.url" class="author">
      <img :src="author.image_url" :alt="author.name" />
      <span>
        <strong>{{ author.name }}</strong>
        <small>{{ author.title }}</small>
      </span>
    </a>

    <p class="tags">
      <span v-for="tag in post.tags" :key="tag" class="tag">{{ tag }}</span>
    </p>
  </div>
</template>

<style scoped>
.meta {
  margin-bottom: 1.5rem;
}

.meta p {
  margin: 0.4rem 0;
}

.date {
  color: var(--vp-c-text-2);
  font-size: 0.9rem;
}

.author {
  display: inline-flex;
  align-items: center;
  gap: 0.75rem;
  margin: 0.5rem 0;
}

.author img {
  width: 2.5rem;
  height: 2.5rem;
  border-radius: 50%;
}

.author span {
  display: flex;
  flex-direction: column;
  line-height: 1.3;
}

.author small {
  color: var(--vp-c-text-2);
}

.tags {
  display: flex;
  gap: 0.5rem;
}

.tag {
  padding: 0.1rem 0.6rem;
  background-color: #242424;
  font-size: 0.8rem;
}
</style>
