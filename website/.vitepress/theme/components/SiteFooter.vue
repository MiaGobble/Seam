<script setup lang="ts">
const columns = [
  {
    title: 'Docs',
    links: [
      {text: 'Tutorials', href: '/docs/getting-started'},
      {text: 'API', href: '/docs/API/declarations/New'},
    ],
  },
  {title: 'Community', links: [{text: 'Twitter', href: 'https://x.com/iGottic_Real'}]},
  {
    title: 'More',
    links: [
      {text: 'Blog', href: '/blog/'},
      {text: 'GitHub', href: 'https://github.com/MiaGobble'},
    ],
  },
]

const year = new Date().getFullYear()
</script>

<template>
  <footer class="footer">
    <div class="columns">
      <div v-for="column in columns" :key="column.title" class="column">
        <p class="title">{{ column.title }}</p>
        <a v-for="link in column.links" :key="link.text" :href="link.href">{{ link.text }}</a>
      </div>
    </div>
    <p class="copyright">Copyright © {{ year }} Seam. Made by Mia Gobble.</p>
  </footer>
</template>

<style scoped>
/* Sits above the fixed sidebar so it spans the full width, like the old site */
.footer {
  position: relative;
  z-index: calc(var(--vp-z-index-sidebar) + 1);
  padding: 1.25rem 1rem 2rem;
  background-color: #101010;
  color: var(--vp-c-text-2);
  text-align: center;
}

.columns {
  display: flex;
  flex-direction: column;
  justify-content: center;
  gap: 1.5rem;
}

.column {
  display: flex;
  flex-direction: column;
  gap: 0.4rem;
}

.title {
  color: var(--vp-c-text-1);
  font-weight: 700;
}

.column a:hover {
  color: var(--vp-c-text-1);
}

.copyright {
  margin-top: 2rem;
  font-size: 0.9rem;
}

@media (min-width: 768px) {
  .columns {
    flex-direction: row;
    gap: 2.5rem;
  }
}
</style>
