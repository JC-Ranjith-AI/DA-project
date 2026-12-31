-- STEP 3 of 3: run schema.sql first, then load_data.sql, then this file.
USE noshowguard;

-- TASK 2.1
SELECT (SELECT COUNT(*) FROM clinics) AS clinics,COUNT(*) AS appointments,SUM(no_show) AS no_shows
FROM appointments;

-- Duplicate insert test. Remove the "-- " from the INSERT line and run it alone.
-- (it must FAIL, because A0001 already exists)
-- Error Code: 1062. Duplicate entry 'A0001' for key 'appointments.PRIMARY'
-- INSERT INTO appointments VALUES('A0001','P1','C01','2025-01-01','2025-01-05',30,'F',5.0,500,'App','Consultation','Yes',0,'Attended',4,0);

-- TASK 2.2
SELECT c.clinic_name,c.city,COUNT(*) AS appointments, SUM(a.no_show) AS no_shows,ROUND(100.0*SUM(a.no_show)/COUNT(*),1) AS no_show_pct
FROM appointments a
join clinics c
ON a.clinic_id=c.clinic_id
GROUP BY c.clinic_id,c.clinic_name,c.city
HAVING COUNT(*)>=95
ORDER BY no_show_pct DESC;

-- same query without HAVING 
SELECT c.clinic_name,c.city,COUNT(*) AS appointments, SUM(a.no_show) AS no_shows,ROUND(100.0*SUM(a.no_show)/COUNT(*),1) AS no_show_pct
FROM appointments a
join clinics c
ON a.clinic_id=c.clinic_id
GROUP BY c.clinic_id,c.clinic_name,c.city
ORDER BY no_show_pct DESC;

-- Task 2.3 lead time bands
SELECT CASE WHEN lead_days<=7 THEN '1-7'
			WHEN lead_days<=14 THEN '8-14'
            WHEN lead_days<=30 THEN '15-30'
            ELSE '31+' END AS LEAD_BAND,
            COUNT(*) AS appointments,
            SUM(no_show) AS no_shows,
            ROUND(100.0*SUM(no_show)/COUNT(*),1) AS no_show_pct
 FROM appointments 
 GROUP BY lead_band
 ORDER BY MIN(lead_days);
 
 -- task 2.4 monthly trends
WITH monthly AS (
                  SELECT SUBSTR(appt_date,1,7) AS month,
                        COUNT(*) AS appointments,
						ROUND(100.0*SUM(no_show)/COUNT(*),1) AS no_show_pct
                  FROM appointments 
                  GROUP BY SUBSTR(appt_date,1,7)
                  )
                  
                  SELECT month,appointments,no_show_pct,
                        ROUND(no_show_pct-LAG(no_show_pct)
                        OVER(ORDER BY month),1) AS change_pp  
                        FROM monthly
                        ORDER BY month;
					             
-- task2.5 rank clinics inside each city 
WITH clinic_rates AS (
                       SELECT c.clinic_name AS clinic ,c.city,
                       100.0*SUM(a.no_show)/COUNT(*) AS raw_pct,
                       ROUND(100.0*SUM(a.no_show)/COUNT(*),1) AS no_show_pct
                       FROM appointments a
join clinics c
ON a.clinic_id=c.clinic_id
GROUP BY c.clinic_id,c.clinic_name,c.city)

                       SELECT clinic,city,no_show_pct,
                       RANK()OVER(PARTITION BY city ORDER BY raw_pct DESC) AS rank_in_city,
                       CASE WHEN raw_pct>(SELECT 100.0*SUM(no_show)/COUNT(*) FROM appointments) THEN 'above'
			WHEN raw_pct<(SELECT 100.0*SUM(no_show)/COUNT(*) FROM appointments) THEN 'below'
            ELSE 'equal' END AS vs_overall
            FROM clinic_rates
            ORDER BY city,rank_in_city;
