# Seam documentation

VitePress site for [Seam](https://github.com/MiaGobble/Seam).

```sh
cd website
npm install
npm start
```

Production build:

```sh
npm run build
```

Docs pages are ordered by `sidebar_position` frontmatter, and each folder's `_category_.json` sets its sidebar label and position. Blog posts need `title`, `date`, `authors`, and `tags` frontmatter, with `<!-- truncate -->` marking the end of the excerpt.
