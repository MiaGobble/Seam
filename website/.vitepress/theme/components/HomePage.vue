<script setup lang="ts">
import {useData} from 'vitepress'

const {site} = useData()
</script>

<template>
  <main class="hero">
    <div class="inner">
      <h1 class="tagline">{{ site.description }}</h1>

      <section class="features">
        <div class="feature">
          <h3>Easy to learn</h3>
          <p>A simple and flexible API allows you to do less learning and more developing.</p>
        </div>
        <div class="feature">
          <h3>Flexible and scalable</h3>
          <p>Seam is built for projects of any size; be one person or one hundred, and it will scale with you.</p>
        </div>
        <div class="feature">
          <h3>Great for animation</h3>
          <p>Smooth animations that feel natural and responsive are built-in to this library.</p>
        </div>
        <div class="feature">
          <h3>Light as feathers</h3>
          <p>Seam has a small footprint with excellent performance, even when compared to other state managers.</p>
        </div>
      </section>

      <section class="cta">
        <h3>It's time to make games better</h3>
        <p>It's open-source and free, so give it a spin and see what you think. You can always get support here: https://discord.gg/k5MaZEU8sm</p>
      </section>

      <div class="buttons">
        <a href="/docs/getting-started" class="button primary">API</a>
        <a href="/blog/" class="button">Blog</a>
      </div>
    </div>
  </main>
</template>

<style scoped>
.hero {
  display: flex;
  justify-content: center;
  padding: 5rem 1rem;
  text-align: center;
}

.inner {
  max-width: 1100px;
}

.tagline {
  margin-bottom: 1.5rem;
  color: var(--vp-c-text-2);
  font-size: 2.8rem;
  font-weight: 900;
  line-height: 1.05;
}

.features {
  display: grid;
  grid-template-columns: repeat(2, 1fr);
  gap: 1.5rem;
  margin-top: 1rem;
}

.feature,
.cta {
  text-align: left;
}

.feature h3,
.cta h3 {
  margin: 0 0 0.6rem;
  font-size: 2rem;
  font-weight: 600;
  line-height: 1.02;
}

.feature p,
.cta p {
  margin: 0;
  color: var(--vp-c-text-2);
  font-size: 0.95rem;
}

.cta {
  margin: 1.25rem 0 1rem;
}

.buttons {
  display: flex;
  flex-wrap: wrap;
  gap: 0.75rem;
  margin-bottom: 2.5rem;
  padding-top: 0.8rem;
}

.button {
  padding: 0.6rem 1rem;
  background-color: #303030;
  color: #ffffff;
  font-weight: 900;
}

.button.primary {
  background-color: #dbdbdb;
  color: #000000;
}

@media (max-width: 700px) {
  .features {
    grid-template-columns: 1fr;
  }

  .tagline {
    font-size: 1.9rem;
  }
}
</style>
