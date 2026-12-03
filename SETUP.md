# HealthBridge — setup & deployment guide

A React + Vite healthcare appointment platform for a university project. It includes Supabase email/password authentication, patient dashboard, appointment requests, a protected admin dashboard, a Supabase SQL schema with Row Level Security, and Netlify deployment configuration.

## 1. Requirements
- Node.js 20 or newer
- A free Supabase account
- A free Netlify account
- GitHub account (recommended for Netlify deployment)

## 2. Run locally
1. Extract the ZIP and open this folder in VS Code.
2. Open a terminal in this folder and run `npm install`.
3. Copy `.env.example` to `.env`.
4. In Supabase, create a project. Open **Project Settings → API** and copy the Project URL and `anon` / publishable key into `.env`:
   - `VITE_SUPABASE_URL=...`
   - `VITE_SUPABASE_ANON_KEY=...`
5. In Supabase **SQL Editor**, run all contents of `supabase/schema.sql`.
6. In Supabase **Authentication → URL Configuration**, add your local URL `http://localhost:5173` to the allowed redirect URLs.
7. Run `npm run dev` and open the local address shown in the terminal.

## 3. Create the first administrator
1. Sign up normally through the website.
2. In Supabase → Authentication → Users, copy that user's UUID.
3. In SQL Editor run (replace the UUID):
   `update public.profiles set role = 'admin' where id = 'YOUR-AUTH-USER-UUID';`
4. Sign out and sign back in. The Admin link should appear.
Never add an admin role field to the public signup form.

## 4. Deploy free on Netlify
1. Push this project to a GitHub repository.
2. In Netlify choose **Add new site → Import an existing project** and connect the repository.
3. Build command: `npm run build`; publish directory: `dist`. `netlify.toml` already contains these settings.
4. In Netlify **Site configuration → Environment variables**, add the same two variables from `.env`.
5. Deploy. Netlify will provide a free `*.netlify.app` subdomain. You can rename the site/subdomain in Site settings if the name is available.
6. In Supabase **Authentication → URL Configuration**, set the deployed Netlify URL as the Site URL and add it to Redirect URLs.
7. Trigger a fresh deploy after changing environment variables.

## 5. Payment integration — important limitation
The interface and database table include payment record support, but a real JazzCash, Easypaisa or card payment is **not activated** in this starter project. Live payments require:
- A merchant account and credentials approved by the payment provider.
- A trusted server-side endpoint (for example, Supabase Edge Function) to create payment sessions and verify signed callbacks.
- A verified transaction before changing a payment record to `paid`.

Do not put merchant secrets, card data, Supabase service-role keys, or payment signing keys in frontend code or `VITE_` environment variables. Do not mark a payment successful based only on a browser redirect. Never collect/store card numbers or CVV in this app.

## 6. Live testing checklist
After configuring Supabase and deploying:
- [ ] Home page loads on desktop and mobile.
- [ ] Sign up with a new email; verify email if confirmation is enabled.
- [ ] Sign in with correct credentials; incorrect password is rejected.
- [ ] A profile row is created automatically.
- [ ] Patient can request an appointment.
- [ ] Patient can only see their own appointments.
- [ ] Promote one account to admin using the SQL command above.
- [ ] Admin can view appointment requests and change their status.
- [ ] A normal patient cannot access admin data or update appointment status.
- [ ] Netlify direct routes `/login`, `/signup`, `/dashboard`, `/admin` load after refresh.
- [ ] Confirm payment gateway only after merchant sandbox and callback verification tests.

## 7. Scope and safety
This is an educational project starter, not a licensed medical service. The sample doctors and fees are demonstration data. Do not use it for real patient care or store real medical records until privacy, security, legal, and operational requirements have been reviewed. It is not an emergency service.

## Troubleshooting
- **"Connect your Supabase project first"**: check `.env` names and values, then restart Vite.
- **Profile not created**: check the signup trigger in Supabase SQL Editor and database logs.
- **No doctors in appointment form**: confirm the SQL seed rows exist and are active.
- **Admin link missing**: verify the profile role is `admin`, then sign out/in.
- **Netlify refresh shows 404**: confirm `netlify.toml` is present and deployed.
