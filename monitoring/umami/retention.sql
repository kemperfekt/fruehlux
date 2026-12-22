-- Monthly totals first, then delete single records after 90 days (ADR-0037).
BEGIN;
SELECT now() - interval '90 days' AS cutoff \gset

-- Only months whose records are all still present are counted (again).
CREATE TEMP TABLE recent ON COMMIT DROP AS
SELECT date_trunc('month', created_at)::date AS month, *
FROM website_event
WHERE date_trunc('month', created_at) >= :'cutoff'::timestamptz;

DELETE FROM totals.monthly WHERE month >= :'cutoff'::timestamptz;
INSERT INTO totals.monthly (month, website_id, kind, name, total)
SELECT month, website_id, 'visits', '', count(DISTINCT visit_id) FROM recent GROUP BY 1, 2
UNION ALL
SELECT month, website_id, 'page', url_path, count(*) FROM recent WHERE event_type = 1 GROUP BY 1, 2, 4
UNION ALL
SELECT month, website_id, 'source', referrer_domain, count(*) FROM recent
WHERE event_type = 1 AND referrer_domain <> '' GROUP BY 1, 2, 4
UNION ALL
SELECT month, website_id, 'campaign', concat_ws(' / ', utm_source, utm_medium, utm_campaign), count(*) FROM recent
WHERE event_type = 1 AND coalesce(utm_source, utm_medium, utm_campaign) IS NOT NULL GROUP BY 1, 2, 4
UNION ALL
SELECT month, website_id, 'event', event_name, count(*) FROM recent
WHERE event_type = 2 AND event_name IS NOT NULL GROUP BY 1, 2, 4;

-- Every table that holds records of visits. A sender can set the time of a
-- record, so records from the future go as well.
SELECT format('DELETE FROM %I.%I WHERE created_at < %L OR created_at > now() + interval ''1 day''',
              table_schema, table_name, :'cutoff')
FROM information_schema.columns
WHERE table_schema = 'public' AND column_name = 'created_at'
  AND table_name IN ('website_event', 'event_data', 'session', 'session_data', 'session_link', 'revenue',
                     'session_replay', 'session_replay_saved', 'heatmap_event', 'error_event', 'error_issue')
\gexec
COMMIT;
