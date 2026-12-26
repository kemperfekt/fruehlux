-- Daily report of totals (ADR-0040) as one JSON document. It holds no visitor
-- code, no time of a visit and no combination of two properties. A page, source
-- or campaign is named only with at least 3 in 28 days, the rest is one sum;
-- an average needs at least 3 visits.
-- Days are those of the owner's time zone; today is not complete and left out.
SET TIME ZONE 'Europe/Berlin';
WITH events AS (
    SELECT created_at::date AS day, current_date - created_at::date AS age, *
    FROM website_event
    WHERE website_id = '6f0f5a3e-2f0b-4c55-9a53-6d1d6b7f3c21'
      AND created_at >= (current_date - 28)::timestamptz
      AND created_at < current_date::timestamptz
), views AS (
    SELECT * FROM events WHERE event_type = 1
), visits AS (
    -- The time between the first and the last view; unknown for a single view.
    -- The visitor code changes every day, so a visitor counts once per day.
    SELECT visit_id, session_id, min(day) AS day, max(age) AS age, count(*) AS views,
           extract(epoch FROM max(created_at) - min(created_at)) AS seconds,
           (array_agg(url_path ORDER BY created_at, event_id))[1] AS entry
    FROM views GROUP BY visit_id, session_id
), periods (period, first, last) AS (
    VALUES ('last_7', 1, 7), ('previous_7', 8, 14), ('last_28', 1, 28)
), summary AS (
    SELECT period, jsonb_build_object(
        'daily_visitors', count(DISTINCT (session_id, day)) FILTER (WHERE visit_id IS NOT NULL),
        'visits', count(visit_id),
        'views', coalesce(sum(views), 0),
        'visits_with_several_views', count(*) FILTER (WHERE views > 1),
        'average_seconds_of_these',
            CASE WHEN count(*) FILTER (WHERE views > 1) >= 3 THEN round(avg(seconds) FILTER (WHERE views > 1)) END
    ) AS figures
    FROM periods LEFT JOIN visits ON age BETWEEN first AND last GROUP BY period
), days AS (
    SELECT d::date AS day, count(DISTINCT session_id) AS visitors, count(visit_id) AS visits,
           coalesce(sum(views), 0) AS views
    FROM generate_series(current_date - 14, current_date - 1, interval '1 day') AS d
    LEFT JOIN visits ON visits.day = d::date GROUP BY 1
), items (kind, name, age) AS (
    SELECT 'pages', url_path, age FROM views
    UNION ALL SELECT 'entry_pages', entry, age FROM visits
    UNION ALL SELECT 'languages', CASE WHEN url_path LIKE '/en/%' THEN 'en' WHEN url_path LIKE '/de/%' THEN 'de' END, age
    FROM views
    UNION ALL SELECT 'sources', referrer_domain, age FROM views WHERE referrer_domain <> ''
    UNION ALL SELECT 'campaigns', concat_ws(' / ', utm_source, utm_medium, utm_campaign), age FROM views
    WHERE coalesce(utm_source, utm_medium, utm_campaign) IS NOT NULL
    UNION ALL SELECT 'contacts', event_name, age FROM events
    WHERE event_type = 2 AND event_name IN ('contact-email', 'contact-phone', 'contact-linkedin', 'contact-github')
), named AS (
    -- Contact clicks are the main figure and say nothing about a visit.
    SELECT kind, age, CASE WHEN kind IN ('contacts', 'languages')
        OR count(*) OVER (PARTITION BY kind, name) >= 3 THEN name END AS name
    FROM items
), lists AS (
    SELECT kind, jsonb_agg(jsonb_build_object('name', name, 'last_7', last_7, 'previous_7', previous_7,
                                              'last_28', last_28) ORDER BY name IS NULL, last_28 DESC, name) AS rows
    FROM (SELECT kind, name, count(*) FILTER (WHERE age <= 7) AS last_7,
                 count(*) FILTER (WHERE age BETWEEN 8 AND 14) AS previous_7, count(*) AS last_28
          FROM named GROUP BY kind, name) AS grouped
    GROUP BY kind
)
SELECT jsonb_build_object(
    'version', 1,
    'until', current_date - 1,
    'summary', (SELECT jsonb_object_agg(period, figures) FROM summary),
    'days', (SELECT jsonb_agg(to_jsonb(days) ORDER BY day) FROM days),
    'lists', coalesce((SELECT jsonb_object_agg(kind, rows) FROM lists), '{}')
);
