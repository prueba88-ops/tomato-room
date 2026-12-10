# 🍅 Tomato Room
Static app (no build step): `index.html` + `config.js`, backed by Supabase.

## Setup
1. Create a project at supabase.com.
2. SQL Editor → paste and run `schema.sql` (tables, RLS, realtime, storage bucket).
3. Authentication → Providers: keep **Email** on. For quick testing, turn off "Confirm email"; otherwise users confirm via email first.
4. Put your Project URL and anon key into `config.js`.
5. Test locally: `npx serve .` and open the URL.

## Deploy on Vercel
Push this folder to GitHub → Vercel → Import → Framework "Other", no build command, output directory `.` (or run `npx vercel` in this folder).
Then in Supabase → Authentication → URL Configuration, set **Site URL** to your Vercel URL (needed for email confirmation links).

## Using it
- First login creates room "2027". Use the dropdown to switch, ＋ for a new year room, ✎ to rename.
- 🔗 copies an invite link (`?join=CODE`). Friends sign up/in and are added to the room automatically.
- Tomato: tap 🍅 to aim, then tap any item/spot. Tap 🍅 again with nothing chosen to hit the newest object. Esc cancels.
- Select an item for handles: ⟳ rotate, ⤡ resize, ✎ edit text, ✕ delete. Tap a swatch to recolor a selected note.
