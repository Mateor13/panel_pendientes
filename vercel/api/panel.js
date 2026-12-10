// Intermediario en Vercel. La lógica está en ../nucleo.mjs (compartida con Cloudflare Pages).
import { atender } from '../nucleo.mjs';

export default async function handler(req, res) {
  if (req.method !== 'POST') {
    res.setHeader('Allow', 'POST');
    return res.status(405).json({ ok: false, error: 'Usa POST.' });
  }
  res.setHeader('Cache-Control', 'no-store');
  res.status(200).json(await atender(req.body, process.env));
}
