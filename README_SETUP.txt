# CampusCare + Supabase setup

## 1. Create your Supabase project
1. Open https://supabase.com/dashboard and create a project.
2. Wait for the database to finish provisioning.
3. Open **Project Settings → API** (or **Data API**) and copy:
   - Project URL
   - `anon` / publishable public key
   Never put the `service_role` / secret key in website code.

## 2. Create the database
1. Open **SQL Editor → New query**.
2. Open `supabase_schema.sql`, copy all its contents, paste into the SQL Editor.
3. Click **Run**.

## 3. Configure the website
1. Open `index.html` in a code editor.
2. Find:
   `const SUPABASE_URL = "YOUR_SUPABASE_PROJECT_URL";`
   `const SUPABASE_ANON_KEY = "YOUR_SUPABASE_ANON_KEY";`
3. Replace the placeholders with your Project URL and anon/public key.
4. Save the file.

## 4. Auth setting for roll-number demo accounts
The requested student address format (e.g. `25014198-149@gmail.com`) may not be a real inbox.
For a classroom prototype, in **Authentication → Providers → Email**, turn off **Confirm email** so students can sign up without opening a confirmation email. This means those addresses are identifiers only and email verification is not taking place. For a real university deployment, use university-issued email/SSO or a proper verified identity flow.

## 5. Create and approve the administrator
1. Open the website, choose **Admin Portal**, then **Register new**.
2. Register using the administrator's real email and a strong password.
3. In Supabase **SQL Editor**, run this command after replacing the email:
   `update public.profiles set role = 'admin' where email = 'admin@university.edu';`
4. Sign out and sign back in through Admin Portal.
   Admin registration alone does NOT grant admin permissions.

## 6. Run / publish
Open `index.html` in a browser while connected to the internet. The Supabase JS library is loaded from a CDN.
For public hosting, deploy the folder to a static host such as Netlify or Cloudflare Pages. The database remains in Supabase.

## What works
- Student registration using roll number transformed to `rollnumber@gmail.com`.
- Admin account registration using a real email, followed by manual role approval.
- Student complaint submission into Supabase.
- Admin dashboard reads all complaints.
- Realtime subscription refreshes the dashboard when complaints are inserted or updated.
- Admin assigns department / worker, updates status and writes solution.
- Row Level Security restricts students to their own complaints and blocks student updates.

## Important limitations
- This is a starter integration, not a production-ready university identity system.
- Student email addresses built from roll numbers are not verified inboxes.
- Keep the anon/public key in frontend only; never expose a service-role/secret key.
- Protect admin account creation and role promotion. Only a trusted project owner should run the admin promotion SQL.
