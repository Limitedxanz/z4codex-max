/**
 * Vercel Serverless Function: EasyDonate donations proxy
 *
 * Required Vercel Environment Variable:
 *   EASYDONATE_API_KEY (Secret; Production and Preview as needed)
 *
 * This function keeps the API key on the server. Never move it into index.html.
 * EasyDonate API docs: https://docs.easydonate.app/developer/quickstart/
 */
module.exports = async function handler(req, res) {
  res.setHeader('Cache-Control', 'private, no-store, max-age=0');
  res.setHeader('X-Content-Type-Options', 'nosniff');

  if (req.method !== 'GET') {
    res.setHeader('Allow', 'GET');
    return res.status(405).json({ error: 'Method not allowed' });
  }

  const apiKey = process.env.EASYDONATE_API_KEY;
  if (!apiKey) {
    return res.status(500).json({
      error: 'Server is missing EASYDONATE_API_KEY environment variable'
    });
  }

  const rawPage = Array.isArray(req.query.page) ? req.query.page[0] : req.query.page;
  const page = rawPage === undefined ? 1 : Number.parseInt(rawPage, 10);
  if (!Number.isInteger(page) || page < 1 || page > 1000) {
    return res.status(400).json({ error: 'Invalid page. Use an integer from 1 to 1000.' });
  }

  const controller = new AbortController();
  const timeout = setTimeout(() => controller.abort(), 12000);

  try {
    // The EasyDonate Quickstart documents this endpoint for listing donations.
    const upstream = await fetch(
      `https://api.easydonate.app/api/v1/donations?page=${page}`,
      {
        method: 'GET',
        headers: {
          Authorization: `Bearer ${apiKey}`,
          Accept: 'application/json'
        },
        signal: controller.signal
      }
    );

    const bodyText = await upstream.text();
    let body;
    try {
      body = bodyText ? JSON.parse(bodyText) : {};
    } catch {
      body = { message: 'EasyDonate returned a non-JSON response.' };
    }

    if (!upstream.ok) {
      // Do not return request headers or the API key to the browser.
      const safeMessage =
        upstream.status === 401 ? 'EasyDonate rejected the API key.' :
        upstream.status === 403 ? 'API key is missing the required scope or API access.' :
        upstream.status === 429 ? 'EasyDonate rate limit reached. Try again later.' :
        'EasyDonate request failed.';
      return res.status(upstream.status).json({
        error: safeMessage,
        upstreamStatus: upstream.status
      });
    }

    return res.status(200).json(body);
  } catch (error) {
    const timedOut = error && error.name === 'AbortError';
    return res.status(timedOut ? 504 : 502).json({
      error: timedOut ? 'EasyDonate request timed out.' : 'Unable to reach EasyDonate.'
    });
  } finally {
    clearTimeout(timeout);
  }
};
