# SAMIGOLD EDUCATIONAL HUB

A responsive React + Vite PWA starter for the unified **Champions Arena** and **SAMIGOLD Live Classes** experience.

## What's included

- Responsive student interface for mobile, tablet and desktop
- Student registration/sign-in screens
- Local demo account mode when Supabase is not configured
- Supabase Auth client integration
- Champions Arena practice flow with shuffled questions, answer review and locally saved results
- Subject learning centre with locally saved lesson bookmarks
- Live class schedule interface
- Team Reading, messaging and notifications interface previews
- Student profile editing
- Administrator workspace preview (not a production role gate)
- PWA manifest, app icon and service worker shell caching
- PostgreSQL schema and Row Level Security starter policies

## Run locally

1. Install Node.js 20 or newer.
2. Extract this folder.
3. Open a terminal in the folder.
4. Run:

```bash
npm install
npm run dev
```

5. Open the local URL printed by Vite, usually `http://localhost:5173`.

Create a production build:

```bash
npm run build
npm run preview
```

## Connect Supabase

1. Create a Supabase project.
2. Open **SQL Editor** in the Supabase dashboard.
3. Run `supabase/schema.sql`.
4. Copy `.env.example` to `.env`.
5. Put your project URL and anon/publishable key in `.env`:

```env
VITE_SUPABASE_URL=https://YOUR_PROJECT_ID.supabase.co
VITE_SUPABASE_ANON_KEY=YOUR_ANON_OR_PUBLISHABLE_KEY
```

6. Restart the Vite dev server.

The SQL creates the core data tables and starter RLS policies. The profile trigger creates a student profile after signup. To grant the first administrator, create and verify that account, then run this in the Supabase SQL editor:

```sql
update public.profiles
set role = 'admin'
where email = 'your-verified-admin-email@example.com';
```

Do not let users choose their own role. Never put a Supabase `service_role` key in browser code.

## Deployment and installation

Deploy the `dist/` directory to a static host that supports HTTPS (for example Vercel, Netlify or Cloudflare Pages). Configure the same environment variables in the hosting dashboard and rebuild.

On Android Chrome, open the deployed HTTPS address and choose **Install app** / **Add to Home screen**. On iPhone Safari, use **Share → Add to Home Screen**. PWA installation and offline caching require HTTPS (localhost is also allowed for development).

## Important implementation boundaries

This repository is a functional frontend starter and local demonstration, not a finished production service for thousands of students.

- Demo-mode registration/profile, practice results, saved lesson names and chat preview are stored in the current browser's local storage.
- The sample question bank is deliberately small and illustrative. Add reviewed, licensed JAMB-style content through a protected admin workflow before real examinations.
- Live class cards do not start a meeting by themselves. Add a real Zoom/Meet/WebRTC meeting URL and implement secure attendance and launch rules.
- Video/audio uploads, push notifications, group chat, realtime messaging, competition scoring, cloud result sync and full admin CRUD need their corresponding storage buckets, Edge Functions, realtime subscriptions and UI workflows. Do not represent these preview screens as already connected.
- Service worker caches the application shell and same-origin GET responses. It does not automatically download protected lesson media or synchronise offline writes.
- Supabase email confirmation and password reset flows should be configured in the Supabase Auth settings before public launch.
- Review and test every RLS policy with separate student, tutor and admin accounts. The SQL is a starting point, not a substitute for a security audit.

## Suggested production milestones

1. Configure Supabase Auth, profiles, role provisioning and RLS tests.
2. Implement question-bank CRUD, exam session persistence and server-side score validation.
3. Add Storage buckets and signed download URLs for lessons and avatars.
4. Add realtime messages, group membership, notifications and presence.
5. Integrate a live-class provider and web push notifications.
6. Add IndexedDB queues and conflict-aware background sync for offline changes.
7. Load-test, accessibility-test and security-review before opening registration widely.

## Brand

**SAMIGOLD EDUCATIONAL HUB**  
CHAMPIONS ARENA × SAMIGOLD LIVE CLASSES  
Learn with purpose. Achieve with confidence.
