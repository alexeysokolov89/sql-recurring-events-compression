-- Two-level compression of recurring events.
-- Source: dbo.t_tv_schedule
-- Input: 532 records
-- Expected output: 6 periodic ranges

with cte_1_source_data as (
    select distinct
        channel_id,
        program_id,
        cast(start_datetime as time(0)) as start_time,
        datediff(second, start_datetime, end_datetime) as duration_seconds,
        cast(cast(start_datetime as date) as datetime) as start_date
    from dbo.t_tv_schedule
 --   where cast(start_datetime as time(0)) = '08:00:00'
)
,cte_2_date_islands as (
    select
        channel_id,
        program_id,
        start_time,
        duration_seconds,
        start_date,
        datediff(day, '19000101', start_date) -
        row_number() over (
            partition by channel_id, program_id, start_time, duration_seconds
            order by start_date
        ) as island_id
    from cte_1_source_data
)
,cte_3_island_ranges as (
    select
        channel_id,
        program_id,
        start_time,
        duration_seconds,
        min(start_date) as island_start_date,
        max(start_date) as island_end_date,
        datediff(day, min(start_date), max(start_date)) + 1 as island_length_days,
        island_id
    from cte_2_date_islands
    group by
        channel_id, program_id, start_time, duration_seconds, island_id
)
,cte_4_interval_gaps as (
    select
        channel_id,
        program_id,
        start_time,
        duration_seconds,
        island_start_date,
        island_end_date,
        island_length_days,
        island_id,
        isnull(
            datediff(day,
                lag(island_end_date) over (
                    partition by channel_id, program_id, start_time, duration_seconds
                    order by island_id
                ),
                island_start_date
            ) - 1, 0
        ) as gap_days
    from cte_3_island_ranges
)
,cte_5_group_boundaries as (
    select
        channel_id,
        program_id,
        start_time,
        duration_seconds,
        island_start_date,
        island_end_date,
        island_length_days,
        gap_days,
        island_id,
        case
            when lag(gap_days) over (
                partition by channel_id, program_id, start_time, duration_seconds
                order by island_id
            ) = gap_days
            and lag(island_length_days) over (
                partition by channel_id, program_id, start_time, duration_seconds
                order by island_id
            ) = island_length_days
            then 0
            else 1
        end as is_new_group
    from cte_4_interval_gaps
)
,cte_6_periodic_groups as (
    select
        channel_id,
        program_id,
        start_time,
        duration_seconds,
        island_start_date,
        island_end_date,
        island_length_days,
        gap_days,
        sum(is_new_group) over (
            partition by channel_id, program_id, start_time, duration_seconds
            order by island_id
            rows unbounded preceding
        ) as periodic_group_id
    from cte_5_group_boundaries
)
select
    channel_id,
    program_id,
    start_time,
    duration_seconds,
    min(island_start_date) as range_start_date,
    max(island_end_date) as range_end_date,
    island_length_days,
    gap_days
from cte_6_periodic_groups
group by channel_id, program_id, start_time, duration_seconds, periodic_group_id, island_length_days, gap_days
order by channel_id, program_id, range_start_date, start_time;
