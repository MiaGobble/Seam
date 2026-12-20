<script setup lang="ts">
import {useData} from 'vitepress'

type Clip = {game: string; feature: string; youtube: string}

const {frontmatter} = useData()
const clips: Clip[] = frontmatter.value.clips ?? []
</script>

<template>
  <div v-if="clips.length" class="clips">
    <figure v-for="clip in clips" :key="clip.youtube" class="clip">
      <iframe
        :src="`https://www.youtube-nocookie.com/embed/${clip.youtube}?rel=0`"
        :title="`${clip.game}: ${clip.feature}`"
        loading="lazy"
        allow="accelerometer; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share"
        referrerpolicy="strict-origin-when-cross-origin"
        allowfullscreen
      ></iframe>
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

.clip iframe {
  display: block;
  width: 100%;
  aspect-ratio: 16 / 9;
  border: 0;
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
