# SAVEPOINT — Game Journal

A full-stack starter for a Letterboxd-inspired gaming journal. Built with React + Vite, Supabase Auth/Postgres, an IGDB search Edge Function, and Vercel hosting.

## What is included

- Email/password registration and sign-in (Supabase Auth)
- Personal profile created automatically at registration
- Game diary with status, 0–5 star rating, hours, platform, date, and review
- Search IGDB through a Supabase Edge Function (Twitch credentials never go in browser code)
- Personal library and game discovery
- Custom lists
- Basic community activity and likes data model
- Responsive dark UI with SAVEPOINT branding

## Before launch: accounts you need

1. GitHub account: https://github.com
2. Supabase account: https://supabase.com
3. Twitch Developer account for IGDB API credentials: https://dev.twitch.tv/console/apps
4. Vercel account: https://vercel.com

All offer free tiers, but free-tier limits and third-party terms can change.

## Step 1 — Create your Supabase project

1. Sign in to Supabase and choose **New project**.
2. Name it `savepoint` and choose a strong database password. Save that password somewhere safe.
3. Wait for the project to finish provisioning.
4. Open **SQL Editor → New query**.
5. Open `supabase/schema.sql` from this project, copy its entire contents, paste into SQL Editor, and click **Run**.
6. Go to **Project Settings → API** (or **Data API / API Keys**, depending on the current dashboard).
7. Copy the Project URL and the publishable/anon key. These are used in the browser. Never use the `service_role` or secret key in frontend code.

## Step 2 — Create IGDB credentials

IGDB access is provided through Twitch's developer platform.

1. Go to https://dev.twitch.tv/console/apps and register an application.
2. Give it a name such as `SAVEPOINT`.
3. Use `http://localhost` as the OAuth Redirect URL if the form requires one for this server-to-server use; choose the appropriate application category shown by Twitch.
4. Create the app and copy its **Client ID** and **Client Secret**. Treat the secret like a password.
5. Do not put either secret in `.env.local` or in React code. They will be stored as Supabase Edge Function secrets in Step 4.

## Step 3 — Put the code on GitHub

1. Download and unzip the SAVEPOINT project.
2. Create a new GitHub repository named `savepoint` (public or private).
3. Upload the contents of this folder to the repository. Upload the files inside the folder, not an extra enclosing folder.
4. Make sure `package.json`, `index.html`, `src/`, and `supabase/` are at the repository root.

## Step 4 — Configure and deploy the IGDB function

The simplest reliable method is the Supabase CLI. Install it from https://supabase.com/docs/guides/cli.

Open Terminal (Mac) or PowerShell (Windows), navigate to the unzipped project folder, then run:

```bash
npm install
npx supabase login
npx supabase link --project-ref YOUR_SUPABASE_PROJECT_REF
npx supabase secrets set TWITCH_CLIENT_ID=YOUR_TWITCH_CLIENT_ID TWITCH_CLIENT_SECRET=YOUR_TWITCH_CLIENT_SECRET
npx supabase functions deploy igdb-search
```

Find `YOUR_SUPABASE_PROJECT_REF` in the Supabase project URL: for `https://abcdefgh.supabase.co`, it is `abcdefgh`.

If the CLI asks for a database password, use the database password you saved when creating the project.

## Step 5 — Run the website on your computer

1. In the project folder, make a copy of `.env.example` and name the copy `.env.local`.
2. Open `.env.local` and replace the placeholders:

```env
VITE_SUPABASE_URL=https://YOUR-PROJECT.supabase.co
VITE_SUPABASE_ANON_KEY=YOUR_SUPABASE_PUBLISHABLE_OR_ANON_KEY
```

3. In Terminal/PowerShell, run:

```bash
npm install
npm run dev
```

4. Open the local address Vite prints (usually `http://localhost:5173`).
5. Create an account, sign in, search for a game, and log it.

If you haven't configured Supabase yet, the interface opens in local demo mode. Demo mode is only for preview; it does not provide persistent accounts or cloud-saved data.

## Step 6 — Publish the website with Vercel

1. Push your latest code to GitHub.
2. Sign in to Vercel and click **Add New → Project**.
3. Import the `savepoint` GitHub repository.
4. Vercel should detect Vite. Build command: `npm run build`. Output directory: `dist`.
5. Open **Environment Variables** and add:
   - `VITE_SUPABASE_URL` = your Supabase Project URL
   - `VITE_SUPABASE_ANON_KEY` = your Supabase publishable/anon key
6. Click **Deploy**.
7. Vercel will give you a public `*.vercel.app` URL.

## Step 7 — Configure email confirmation and your domain

1. In Supabase, open **Authentication → URL Configuration**.
2. Set the Site URL to your Vercel URL, e.g. `https://savepoint.vercel.app`.
3. Add that URL to the Redirect URLs allowlist.
4. Test signup and email confirmation. Supabase's default email service is intended for testing; configure custom SMTP before inviting a larger public audience.
5. Buy a domain from a registrar if desired, then add it in Vercel under **Project → Settings → Domains** and follow the DNS instructions Vercel provides.

## Important launch checks

- Test signup, sign-in, sign-out, password reset, and email confirmation.
- Test that one account cannot read or edit another account's private diary entries.
- Review Supabase Auth rate limits and configure CAPTCHA if opening registration publicly.
- Add a privacy policy, terms of service, contact email, and account deletion process before a public launch.
- Review IGDB's current API terms, attribution requirements, and commercial-use rules before monetizing.
- Set up backups and monitor Supabase/Vercel usage. Free plans have limits.
- Do not commit `.env.local`, Twitch secrets, database passwords, or Supabase service-role keys to GitHub.

## Current product scope / honest limitations

This is a working starter, not a finished Letterboxd-scale product. Authentication, the diary, IGDB search, profile basics, lists, and the underlying follow/activity/like database are scaffolded. The initial UI still needs product work for full social networking: public profile pages, follow/unfollow controls, list membership editing, comment threads, moderation/reporting, spoiler controls, robust pagination, notifications, and polished annual recaps. Platform integrations (Steam/PlayStation/Xbox/Nintendo) are not connected. The starter uses user-entered playtime rather than automatically importing sessions.

## Commands

```bash
npm install       # install packages
npm run dev       # local development
npm run build     # production build
npm run preview   # preview production build
```
