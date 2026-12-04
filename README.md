# Pelican on a Bicycle: Benchmaxxed

An endless runner about the SVG pelican on a bicycle, pedalling through the AI 2027 timeline. One HTML file, no build step.

## Play

- **Jump:** Space, Up, or tap the right side of the screen. Hold for a higher jump.
- **Duck:** Down, or hold the left side. Ducking in mid-air slams you down.
- **Trick:** press jump again in mid-air for a backflip.
- **A** lets the autopilot drive (those runs are not ranked). **M** mutes.

Levels advance on score. Each level is an era of the timeline, and the graphics and the pelican upgrade as you go.

## Files

| File | What it is |
|---|---|
| `index.html` | The whole game |
| `og.png` | Link-preview image for social posts |
| `supabase.sql` | One-time database setup for the public leaderboard |

## Hosting on GitHub Pages

1. Push these files to a public repository.
2. In the repository: Settings → Pages → Deploy from a branch → `main`, folder `/ (root)`.
3. The game is then at `https://timthesloth.github.io/pelican-on-a-bicycle/`.

The link-preview tags near the top of `index.html` must contain that full address (search for `og:url`).

## Switching on the leaderboard

Without this step the game still works; the leaderboard just says it is not switched on.

1. Create a free project at supabase.com.
2. Open its SQL editor, paste the contents of `supabase.sql`, and run it.
3. In Project Settings → API, copy the project URL and the publishable (anon) key. These two values are meant to be public.
4. In `index.html`, find the line starting `const CFG=` and fill them in:

```js
const CFG={shareUrl:'',supabaseUrl:'https://YOUR-PROJECT.supabase.co',supabaseKey:'YOUR-PUBLISHABLE-KEY'};
```

Each browser gets a random id and keeps one row: its best score and a tag. Scores are reported by the browser, so a determined person can post a fake one; delete rows from the `scores` table in Supabase to moderate.

## Sharing

- The share button opens the phone's share sheet with the score card image where the browser supports it, and copies the text otherwise.
- Shared links carry a challenge (`?c=<score>-<tag>`), so whoever opens one sees the score to beat.
