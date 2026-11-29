# DCT owner login and visitor count

The site allows only `dctelectricals@gmail.com` to administer the store. Product edits and image uploads are saved to the shared Supabase project. The visitor dashboard reports total visits and estimated unique browsers; it does not identify people.

## One-time setup

1. Create a free project at [supabase.com](https://supabase.com).
2. In the project, open **Project Settings → API**. Copy the **Project URL** and the **anon / publishable key** into `supabase-config.js`. Keep `adminEmail` as `dctelectricals@gmail.com`.
3. Open **SQL Editor**, paste all of `supabase/schema.sql`, and run it.
4. Publish the whole website (the HTML, `supabase-config.js`, and `assets` folder) to an HTTPS website host. In Supabase **Authentication → URL Configuration**, set **Site URL** to that published address and add it to the allowed redirect URLs. Keep email confirmation enabled.
5. On the published website, choose **Admin → Create the owner login**. Use `dctelectricals@gmail.com` and choose a password. Open the confirmation email, then return to the website and sign in.

The database policies authorize the one listed email only. Other accounts cannot edit products, settings, images, or view statistics. Never put a Supabase `service_role` key in the website.

## After setup

- Add products and upload images under **Admin → Products**. Changes are shared with the public site and other devices.
- See **Admin → Visitor count** for total visits and estimated unique browsers. A person using multiple browsers/devices may count more than once.
- To change the only authorized email, update it in `supabase-config.js` and in the `admin_users` table in Supabase SQL Editor. The new owner must confirm their email before signing in.
