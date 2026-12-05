# Pelican on a Bicycle: Benchmaxxed

An endless runner about the SVG pelican on a bicycle, pedalling through the AI 2027 timeline. One HTML file, no build step.

## Play

- **Jump:** Space, Up, or tap anywhere on a touch screen. Hold for a higher jump.
- **Duck:** Down, or swipe down and hold on a touch screen. Ducking in mid-air slams you down.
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
3. The game is then at `https://pelicanonabicycle.com/`.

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

### Lab verification

Players can verify a work email to ride for their lab. The game emails them a one-time code (Supabase Auth); once verified, the server reads the address's domain, tags their score with the lab, and the lab board adds up each lab's members. The bike takes the lab's colours.

Extra setup for this, in the Supabase dashboard:

1. **Authentication > URL Configuration**: set Site URL to `https://pelicanonabicycle.com/`.
2. **Authentication > Emails > Magic Link template**: add `{{ .Token }}` to the body so the email shows the 6-digit code as well as the link.
3. **Authentication > Emails > SMTP**: Supabase's built-in sender only allows a handful of emails an hour. For real traffic, connect an email service (Resend, Postmark, SES) here.

Where the addresses go: they are stored only in Supabase's own `auth.users` table, which the public key cannot read. You see them under **Authentication > Users**. The `scores` table never holds an address, only the lab key.

The domain-to-lab list lives in two places that must match: `LABS` in `index.html` (for the bike colours) and the `lab_domains` table created by `supabase.sql` (the one that counts).

Each browser gets a random id and keeps one row: its best score and a tag. Scores are reported by the browser, so a determined person can post a fake one; delete rows from the `scores` table in Supabase to moderate.

## Sharing

- The share button opens the phone's share sheet with the score card image where the browser supports it, and copies the text otherwise.
- Shared links carry a challenge (`?c=<score>-<tag>`), so whoever opens one sees the score to beat.


## Lab logos

Each lab's logo is a 64-pixel PNG in `labs/`, named by the lab's key in `LABS` (for example `labs/oai.png`). They were taken from each lab's website icon. To add or replace one, drop a PNG in that folder and add the key to `LAB_ICONS` in `index.html`; a lab without a file shows its short text tag.
