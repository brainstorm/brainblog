# BrainBlog

Source of <https://blogs.nopcode.org/brainstorm>, built with [Zola](https://www.getzola.org) 0.23.6.

```
content/          posts, one Markdown file each (plus about.md, _index.md)
static/images/    images and other files, served at /brainstorm/images/...
static/wp-content/ files from the old WordPress blog (partly recovered from the Wayback Machine)
templates/        HTML templates; embeds (youtube, gist, tweet) live in components.html
sass/style.scss   the only stylesheet
build.sh          production build (used by Cloudflare Pages)
```

## Publishing a new post

1. Create `content/YYYY-MM-DD-my-post.md`. The URL becomes `/brainstorm/my-post/`.

   ```markdown
   +++
   title = "My post"
   date = 2026-10-21
   description = "One line used for search engines and link previews."

   [taxonomies]
   tags = ["electronics", "repair"]
   +++

   Text in Markdown...
   ```

   Add `draft = true` to the front matter to keep a post out of the build while you work on it.

2. Put images in `static/images/YYYY/MM/` and reference them like this:

   ```markdown
   ![alt text](/brainstorm/images/2026/10/photo.jpg)
   ```

   Keep photos reasonably small (around 1600px wide and under 500 KB is plenty). For example: `mogrify -resize '1600>' -quality 82 photo.jpg`

3. Optional extras:

   ````markdown
   ```shell,hl_lines=2
   $ code block with line 2 highlighted
   ```

   {{ <youtube id="dQw4w9WgXcQ" /> }}
   {{ <youtube id="dQw4w9WgXcQ" start="90" /> }}
   {{ <gist url="https://gist.github.com/brainstorm/<id>" file="optional.txt" /> }}
   {{ <tweet url="https://twitter.com/braincode/status/<id>" /> }}
   ````

   Text that contains `{{` or `{%` must be wrapped in `{% raw %} ... {% endraw %}`.

4. Preview locally at <http://127.0.0.1:1111/brainstorm/> (reloads on save):

   ```sh
   zola serve -u http://127.0.0.1/brainstorm
   ```

   The `-u` flag makes the local site live under `/brainstorm`, just like production, so image paths work.

5. Publish:

   ```sh
   git add content static && git commit -m "New post: My post" && git push
   ```

   Cloudflare Pages rebuilds and deploys automatically, usually in under a minute.

## Hosting (one-time setup)

Everything (HTML and images) is hosted on **Cloudflare Pages, free plan**:

- unlimited bandwidth and requests for static files
- up to 20,000 files per site and 25 MiB per file (the blog currently has about 500 files and 20 MB)
- 500 builds a month

Setup steps:

1. Push this repo to GitHub or GitLab.
2. Go to Cloudflare dashboard → Workers & Pages → Create → Pages → Connect to Git, and pick the repo.
   - Production branch: `master`
   - Build command: `./build.sh`
   - Build output directory: `public` (or, if Cloudflare created a Worker: deploy command `npx wrangler deploy`, which reads `wrangler.jsonc`)
3. In the Pages project, go to Custom domains → add `blogs.nopcode.org`. The domain is already on Cloudflare, so DNS is set up automatically.
4. Check that the new site works, then delete the old Netlify site.

To deploy without a Git host, build locally and upload the result:

```sh
./build.sh && npx wrangler pages deploy public --project-name brainblog
```

### Large files

Images and files up to 25 MiB go in `static/` and are served by Pages for free. For anything larger (videos, firmware dumps, datasets), use a **Cloudflare R2** bucket:

- 10 GB of storage free
- no egress fees
- connect a custom domain such as `files.nopcode.org` to the bucket

Then link to those files from posts:

```sh
npx wrangler r2 object put brainblog-files/2026/dump.bin --file dump.bin
```

## Upgrading Zola

Bump `ZOLA_VERSION` in `build.sh`, install the same version locally, run `zola build`, and read the
[changelog](https://github.com/getzola/zola/blob/master/CHANGELOG.md) if the build complains.
