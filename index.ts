// Supabase Edge Function: secure IGDB proxy. Twitch credentials stay on the server.
import { serve } from 'https://deno.land/std@0.224.0/http/server.ts';
const cors = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
};
serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: cors });
  try {
    const { query } = await req.json();
    if (typeof query !== 'string' || query.trim().length < 2 || query.length > 100) {
      return new Response(JSON.stringify({ error: 'Enter at least 2 characters.' }), { status: 400, headers: { ...cors, 'Content-Type': 'application/json' } });
    }
    const clientId = Deno.env.get('TWITCH_CLIENT_ID');
    const clientSecret = Deno.env.get('TWITCH_CLIENT_SECRET');
    if (!clientId || !clientSecret) throw new Error('IGDB is not configured. Add Twitch API credentials to Supabase secrets.');
    const tokenRes = await fetch(`https://id.twitch.tv/oauth2/token?client_id=${clientId}&client_secret=${clientSecret}&grant_type=client_credentials`, { method: 'POST' });
    if (!tokenRes.ok) throw new Error('Could not authenticate with the game database.');
    const { access_token } = await tokenRes.json();
    const igdbRes = await fetch('https://api.igdb.com/v4/games', {
      method: 'POST',
      headers: { 'Client-ID': clientId, 'Authorization': `Bearer ${access_token}`, 'Content-Type': 'text/plain' },
      body: `search "${query.replace(/["\\]/g, '')}"; fields name,summary,first_release_date,cover.url,genres.name,platforms.name; limit 20; where version_parent = null;`
    });
    if (!igdbRes.ok) throw new Error('The game database search failed. Try again.');
    const raw = await igdbRes.json();
    const games = raw.map((g: any) => ({
      igdb_id: g.id,
      name: g.name,
      summary: g.summary || '',
      release_date: g.first_release_date ? new Date(g.first_release_date * 1000).toISOString().slice(0, 10) : null,
      cover: g.cover?.url ? `https:${g.cover.url.replace('t_thumb', 't_cover_big')}` : null,
      genres: (g.genres || []).map((x: any) => x.name),
      platforms: (g.platforms || []).map((x: any) => x.name),
    }));
    return new Response(JSON.stringify({ games }), { headers: { ...cors, 'Content-Type': 'application/json' } });
  } catch (error) {
    return new Response(JSON.stringify({ error: error instanceof Error ? error.message : 'Unexpected error' }), { status: 500, headers: { ...cors, 'Content-Type': 'application/json' } });
  }
});
