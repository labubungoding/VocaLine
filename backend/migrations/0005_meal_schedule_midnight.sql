create or replace function public.claim_due_meal_schedules(p_tz text default 'Asia/Jakarta')
returns setof public.meal_schedules
language plpgsql set search_path = public as $$
declare v_now timestamp := now() at time zone p_tz;
begin
  return query
  with due as (
    select id,
           (v_now::date - case when time_of_day > v_now::time then 1 else 0 end) as fire_date,
           time_of_day
      from public.meal_schedules
     where is_active
  )
  update public.meal_schedules m
     set last_fired_on = d.fire_date
    from due d
   where m.id = d.id
     and (m.last_fired_on is null or m.last_fired_on < d.fire_date)
     and d.fire_date + d.time_of_day <= v_now
     and d.fire_date + d.time_of_day > v_now - interval '10 minutes'
  returning m.*;
end $$;
