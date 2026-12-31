import express from 'express';
import { z } from 'zod';
import config from '@/config';
import { prisma } from '@/util/db';
import { fileUrl } from '@/util/storage';

const escape = (text: string) =>
  text.replace(/[&<>"']/g, c => `&#${c.charCodeAt(0)};`);

const page = (title: string, head: string, body: string) => `<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>${escape(title)}</title>
${head}
</head>
<body style="margin:0;background:#f8fafc;color:#1e293b;font-family:system-ui,sans-serif">
<main style="max-width:480px;margin:0 auto;padding:24px">
<p style="font-size:20px;font-weight:700;color:#ea580c">BarkSocial</p>
${body}
</main>
</body>
</html>`;

/** A page for people without the app. It shows public posts of public profiles only. */
const router = express.Router();
router.get('/p/:id', async (req, res) => {
  const id = z.uuid().safeParse(req.params.id);
  const post = id.success
    ? await prisma.post.findFirst({
        where: {
          id: id.data,
          status: 'ACTIVE',
          visibility: 'PUBLIC',
          author: {
            isPrivate: false,
            hiddenAt: null,
            deletedAt: null,
            owner: { status: 'ACTIVE' },
          },
        },
        include: {
          author: true,
          media: { orderBy: { position: 'asc' }, take: 1 },
        },
      })
    : null;
  res.setHeader('Cache-Control', 'public, max-age=60');
  if (!post) {
    const body = '<h1 style="font-size:20px">This post is not available</h1>';
    res
      .status(404)
      .type('html')
      .send(page('Not available', '', body));
    return;
  }
  const title = `${post.author.name} on BarkSocial`;
  const text = post.caption ?? '';
  // A reel has no picture of its own; its poster frame stands in.
  const first = post.media[0];
  const picture = fileUrl(
    first?.type === 'VIDEO' ? first.thumbKey : first?.key,
  );
  const image = picture && escape(new URL(picture, config.public_url).href);
  const meta = (property: string, content: string) =>
    `<meta property="og:${property}" content="${escape(content)}">`;
  const head = [
    meta('type', 'article'),
    meta('title', title),
    meta('description', text.slice(0, 200)),
    meta('url', `${config.public_url}/share/p/${post.id}`),
    ...(image ? [`<meta property="og:image" content="${image}">`] : []),
  ].join('\n');
  const body = `<h1 style="font-size:20px">${escape(post.author.name)}</h1>
${image ? `<img src="${image}" alt="" style="width:100%;border-radius:20px">` : ''}
<p style="white-space:pre-wrap;overflow-wrap:anywhere">${escape(text)}</p>
<p><a href="barksocial://app/post/${post.id}" style="display:block;padding:12px;border-radius:24px;background:#ea580c;color:#fff;text-align:center;text-decoration:none;font-weight:600">Open in the app</a></p>`;
  res.type('html').send(page(title, head, body));
});

export const ShareRoutes = router;
