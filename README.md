# Noctilume

**Report the light. Win back the night.**

A web app for reporting, mapping and following up light pollution incidents, such as streetlights without an upward shield, floodlights aimed at homes or signs left on all night.

![Noctilume demo: incident map of central Madrid with the list of reports and their status](docs/demo.jpg)

## Features

- **Map of incidents** (Leaflet + OpenStreetMap), coloured by status.
- **Reporting form**: pick a point on the map, add a title, category and description.
- **Status tracking**: signed-in users move each incident through *unreported → reported → resolved*, and the app records who made the change.
- **Search and filters** by text and category.
- **Accounts** with Supabase Auth: register, log in, edit your name and choose the colour of each status on the map.
- **Demo mode** with sample data, which works without any account or database.

Built with Next.js (App Router), TypeScript, Tailwind CSS, Leaflet and Supabase.

## Quick start (demo, no setup)

Requires Node.js 20+.

```bash
npm install
npm run dev
```

Open [http://localhost:3000/demo](http://localhost:3000/demo). The demo uses fictional incidents in Madrid: you can search, filter, focus markers and change statuses, but nothing is saved. If the Supabase variables are not set, the home page shows the demo as well. The base map needs an internet connection.

## Full app with Supabase

1. Create a free project at [supabase.com](https://supabase.com).
2. In the project's **SQL Editor**, run [`supabase/schema.sql`](supabase/schema.sql). It creates the tables, a trigger that fills user profiles on sign-up, and the access rules (Row Level Security).
3. Copy the environment file and add your project's URL and publishable key (**Project Settings → API**):

   ```bash
   cp .env.example .env.local
   ```

   ```env
   NEXT_PUBLIC_SUPABASE_URL=
   NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY=
   NEXT_PUBLIC_BASE_URL=http://localhost:3000
   ```

4. Restart `npm run dev` and open [http://localhost:3000](http://localhost:3000).

### Database

| Table | Contents |
|---|---|
| `incidents` | Title, description, category, coordinates, status (`unreported`, `reported`, `resolved`), marker colour, and who created and last updated it |
| `profiles` | Name and email of each user, kept in sync with Supabase Auth by a trigger |
| `status_colors` | Marker colour for each status, editable from the account page |

Access rules:

- Anyone can view incidents and status colours.
- Only signed-in users can report incidents, always under their own user ID.
- Signed-in users can change an incident's status, and can only record themselves as the person who changed it.
- User profiles (names and emails) are visible only to signed-in users.

## Useful commands

```bash
npm run dev     # development server
npm run build   # production build
npm run lint    # ESLint
```
