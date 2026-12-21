-- Current UTC day. Each send attempt reserves one slot, including failed requests.
SELECT COALESCE(MAX(n),0) AS reserved_today,270-COALESCE(MAX(n),0) AS remaining,
datetime((unixepoch()/86400+1)*86400,'unixepoch') AS reset_utc
FROM limits WHERE k='dispatch:'||((unixepoch()/86400+1)*86400);
