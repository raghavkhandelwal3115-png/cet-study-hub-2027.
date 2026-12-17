# CET Study Hub 2027

A minimal, responsive, multi-user study accountability app for MAH MBA CET 2027. This version upgrades the earlier browser-only starter to a shared Supabase PostgreSQL database with live updates across devices.

## Features

- Nickname + password login (nickname is the public identity; password is the credential).
- Shared group member list.
- Daily targets by subject, chapter, date and optional question count.
- Owners can mark their targets complete or delete them; all members can see the group plan.
- Daily check-ins with study hours, completed work, pending work and tomorrow's improvement.
- Public group doubt corner; users can delete their own doubts.
- Weekly leaderboard based on completed targets, with study hours as a tie-breaker.
- Supabase Realtime subscriptions refresh the group view when shared data changes.
- Responsive desktop and mobile layout.

## 1. Create the cloud database

1. Create a project at [Supabase](https://supabase.com/).
2. Open **SQL Editor** in your Supabase project.
3. Open `supabase/schema.sql` from this project, copy all its contents and run it.
4. In **Project Settings → API**, copy the Project URL and the `anon` / publishable key.

The SQL creates the tables, indexes, profile trigger, Row Level Security policies and Realtime publication membership.

## 2. Configure nickname login

This app uses Supabase email/password authentication behind the scenes. To make nickname login possible without collecting email addresses, it converts each nickname to a reserved internal address (`nickname@cetstudyhub.invalid`). Students still enter only a nickname and password in the app.

In Supabase:
1. Open **Authentication → Providers → Email**.
2. Enable Email provider.
3. Turn **Confirm email** off for this nickname-only setup. Otherwise Supabase will try to send a confirmation email to the reserved internal address and registration cannot complete.
4. Keep password security enabled. Students should use a unique password of at least 8 characters.

Important limitations of nickname-only accounts:
- Nicknames are public and must be unique; they are not secret credentials.
- There is no password reset email because the app does not collect a real email address. If a student forgets their password, an administrator will need to handle account recovery from Supabase or you should add a real email/OTP recovery flow before production use.
- Do not use this approach for sensitive personal information. The group tables are intentionally visible to authenticated group members for accountability.

## 3. Add your Supabase keys

Edit `config.js` and replace the two placeholder values:

```js
window.CET_SUPABASE_URL = 'https://YOUR_PROJECT_ID.supabase.co';
window.CET_SUPABASE_ANON_KEY = 'YOUR_SUPABASE_ANON_OR_PUBLISHABLE_KEY';
```

Only the anon/publishable key belongs in the browser. **Never use the `service_role` key** in `config.js` or any frontend file.

## 4. Run locally

Because this app uses JavaScript modules, open it through a local web server rather than double-clicking `index.html` (which creates a `file://` URL).

If Python is installed, open a terminal in this folder and run:

```bash
python -m http.server 8000
```

Then visit `http://localhost:8000`.

Or use VS Code Live Server.

## 5. Deploy so everyone can use it

### Vercel
1. Push this folder to a GitHub repository.
2. In [Vercel](https://vercel.com/), choose **Add New → Project** and import the repository.
3. Framework preset: **Other**. Build command: leave blank. Output directory: `.`.
4. Deploy. This is a static site; the browser connects directly to Supabase.
5. Share the Vercel URL with your study group.

You can also use Netlify or Supabase Hosting. The site does not depend on your laptop being on after deployment.

## 6. First test

1. Open the deployed URL in one browser and create a nickname/password account.
2. Open the same URL in another browser or phone and create a second account.
3. From the first account, add a target or post a doubt.
4. Confirm the second account sees the update without refreshing.
5. Confirm the second account cannot edit or delete the first account's target.

## Database visibility model

This is a shared accountability group, matching the original CET Study Hub concept:
- Authenticated group members can read profiles, targets, check-ins and doubts.
- Each student can create, update and delete only their own targets and check-ins.
- Each student can create and delete only their own doubts.
- Supabase Row Level Security enforces ownership in the database, not just in the UI.

## Project files

- `index.html` – application layout
- `styles.css` – responsive minimal design
- `app.js` – authentication, Supabase queries, UI and Realtime subscriptions
- `config.js` – Supabase project URL and public anon/publishable key
- `supabase/schema.sql` – database schema, RLS and Realtime setup

## Important

The project is cloud-ready, but it will not sync until you create the Supabase project, run the SQL and add the project URL/key to `config.js`. I cannot create or deploy a cloud database inside your personal Supabase/Vercel accounts without your account authorization.
