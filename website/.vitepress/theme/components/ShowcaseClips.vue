<script setup lang="ts">
import {useData} from 'vitepress'

type Clip = {game: string; feature: string; gif: string}

const {frontmatter} = useData()
const clips: Clip[] = frontmatter.value.clips ?? []
</script>

<template>
  <div v-if="clips.length" class="clips">
    <figure v-for="clip in clips" :key="clip.gif" class="clip">
      <img :src="`/img/showcase/${clip.gif}`" :alt="`${clip.game}: ${clip.feature}`" loading="lazy" />
      <figcaption>
        <span class="game">{{ clip.game }}</span>
        <span class="feature">{{ clip.feature }}</span>
      </figcaption>
    </figure>
  </div>

  <p v-else class="empty">No clips yet. Check back soon!</p>
</template>

<style scoped>
.clips {
  display: grid;
  grid-template-columns: repeat(2, 1fr);
  gap: 1.5rem;
  margin: 1.5rem 0;
}

.clip {
  margin: 0;
  background-color: var(--vp-c-bg-soft);
  border: 1px solid var(--vp-c-divider);
}

.clip img {
  display: block;
  width: 100%;
  aspect-ratio: 16 / 9;
  object-fit: cover;
}

figcaption {
  display: flex;
  flex-direction: column;
  padding: 0.75rem 1rem;
  line-height: 1.4;
}

.game {
  color: var(--vp-c-text-1);
  font-weight: 700;
}

.feature {
  font-size: 0.9rem;
}

.empty {
  padding: 1.5rem;
  text-align: center;
  background-color: var(--vp-c-bg-soft);
  border: 1px solid var(--vp-c-divider);
}

@media (max-width: 700px) {
  .clips {
    grid-template-columns: 1fr;
  }
}
</style>
