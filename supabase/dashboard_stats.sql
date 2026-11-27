-- Run ONCE on the WatchSchedule Supabase project (SQL editor).
-- Read-only, aggregate-only: no names, emails or IDs leave the database.
create or replace function public.admin_dashboard_stats()
returns jsonb
language sql
stable
security definer
set search_path = public, auth
as $$
  select jsonb_build_object(
    'generated_at', now(),
    'signups_total',     (select count(*) from auth.users),
    'signups_7d',        (select count(*) from auth.users where created_at > now() - interval '7 days'),
    'signups_30d',       (select count(*) from auth.users where created_at > now() - interval '30 days'),
    'active_24h',        (select count(*) from auth.users where last_sign_in_at > now() - interval '24 hours'),
    'active_7d',         (select count(*) from auth.users where last_sign_in_at > now() - interval '7 days'),
    'active_30d',        (select count(*) from auth.users where last_sign_in_at > now() - interval '30 days'),
    'confirmed_users',   (select count(*) from auth.users where email_confirmed_at is not null),
    'vessels',           (select count(*) from vessels),
    'onboarding_complete',(select count(*) from profiles where onboarding_complete),
    'onboarding_steps',  (select coalesce(jsonb_object_agg(s, c), '{}') from (select onboarding_step::text s, count(*) c from profiles group by 1) t),
    'payment_status',    (select coalesce(jsonb_object_agg(s, c), '{}') from (select payment_status::text s, count(*) c from profiles group by 1) t),
    'product_tier',      (select coalesce(jsonb_object_agg(s, c), '{}') from (select coalesce(product_tier::text,'none') s, count(*) c from profiles group by 1) t),
    'crew_total',        (select count(*) from crew_members),
    'crew_eligible',     (select count(*) from crew_members where eligible),
    'crew_by_department',(select coalesce(jsonb_object_agg(s, c), '{}') from (select department::text s, count(*) c from crew_members group by 1) t),
    'avg_crew_per_vessel',(select round(coalesce(avg(c),0)::numeric,1) from (select count(*) c from crew_members group by vessel_id) t),
    'schedules_total',   (select count(*) from schedules),
    'schedules_7d',      (select count(*) from schedules where generated_at > now() - interval '7 days'),
    'vessels_with_current_schedule',(select count(distinct vessel_id) from schedules where is_current),
    'charters_booked',   (select count(*) from charter_periods where status = 'booked'),
    'leave_booked',      (select count(*) from crew_leave where status = 'booked'),
    'signups_by_day',    (select coalesce(jsonb_agg(jsonb_build_object('d', d, 'n', n) order by d), '[]')
                            from (select g::date d, (select count(*) from auth.users u where u.created_at::date = g::date) n
                                  from generate_series(current_date - 29, current_date, interval '1 day') g) t)
  );
$$;
revoke all on function public.admin_dashboard_stats() from public;
grant execute on function public.admin_dashboard_stats() to anon, authenticated;
