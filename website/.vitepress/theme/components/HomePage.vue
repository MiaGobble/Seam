<template>
  <main class="hero">
    <div class="inner">
      <img src="/img/seam.png" alt="Seam" class="logo spring-in" />
      <h1 class="tagline spring-in">Code really can be beautiful.</h1>

      <section class="features fade-in">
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

      <section class="demo fade-in">
        <iframe
          src="https://www.youtube-nocookie.com/embed/QdBQnq1L9f8?autoplay=1&mute=1&loop=1&playlist=QdBQnq1L9f8&controls=0&disablekb=1&playsinline=1&rel=0&iv_load_policy=3"
          title="Seam demo"
          loading="lazy"
          allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share"
          referrerpolicy="strict-origin-when-cross-origin"
          allowfullscreen
        ></iframe>
      </section>

      <section class="cta fade-in">
        <h3>It takes just a moment to try</h3>
        <p>It's open-source, free, and easy to use... why not see how much you like it?</p>
      </section>

      <div class="buttons fade-in">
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

.demo {
  margin-top: 1.5rem;
  border: 1px solid var(--vp-c-divider);
  background-color: var(--vp-c-bg-soft);
}

.demo iframe {
  display: block;
  width: 100%;
  aspect-ratio: 16 / 9;
  border: 0;
  /* Plays like a background video: no hover overlay, no click to pause */
  pointer-events: none;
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

/* Sampled from a damped spring (damping ratio 0.7), so it overshoots slightly and settles like Seam's Spring state */
.spring-in {
  animation: spring-in 900ms both linear(0, 0.03, 0.107, 0.211, 0.329, 0.449, 0.563, 0.668, 0.759, 0.836, 0.899, 0.948, 0.985, 1.012, 1.029, 1.04, 1.045, 1.046, 1.044, 1.04, 1.035, 1.03, 1.024, 1.019, 1.014, 1.01, 1.007, 1.004, 1);
}

.tagline.spring-in {
  animation-delay: 80ms;
}

.fade-in {
  animation: fade-in 500ms 350ms both ease-out;
}

@keyframes spring-in {
  from {
    opacity: 0;
    transform: translateY(24px);
  }
}

@keyframes fade-in {
  from {
    opacity: 0;
  }
}

@media (prefers-reduced-motion: reduce) {
  .spring-in,
  .fade-in {
    animation: none;
  }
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
