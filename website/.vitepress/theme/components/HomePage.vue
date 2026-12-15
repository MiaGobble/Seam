<template>
  <main class="hero">
    <div class="inner">
      <img src="/img/seam.png" alt="Seam" class="logo" />
      <h1 class="tagline">Code really can be beautiful.</h1>

      <section class="features">
        <div class="feature">
          <h3>Easy to learn</h3>
          <p>Seam borrows the easiest parts from other libraries while still being feature-rich and production-ready.</p>
        </div>
        <div class="feature">
          <h3>Flexible and scalable</h3>
          <p>Seam is built for projects of any size; be one person or one hundred, and it will scale with you.</p>
        </div>
        <div class="feature">
          <h3>Great for animation</h3>
          <p>Seam comes with spring, tween, and bezier states, alongside other tools to make animation easy in UI and gameplay</p>
        </div>
        <div class="feature">
          <h3>Light as feathers</h3>
          <p>Seam is provably lightweight, being able to handle lots of states and animation at once without a sweat.</p>
        </div>
      </section>

      <section class="cta">
        <h3>It takes just a moment to try</h3>
        <p>It's open-source, free, and easy to use... why not see how much you like it?</p>
      </section>

      <div class="buttons">
        <a href="/docs/getting-started" class="button primary">Tutorials</a>
        <a href="/docs/API/declarations/New" class="button">API</a>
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

.logo {
  display: block;
  width: 320px;
  max-width: 80%;
  margin: 0 auto 2rem;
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

.feature {
  padding: 1.5rem;
  text-align: left;
  background-color: var(--vp-c-bg-soft);
  border: 1px solid var(--vp-c-divider);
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
  justify-content: center;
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
