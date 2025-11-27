-- 1.Create a CTE to calculate service statistics, then query from it.
use hospital;
WITH service_stats AS (
    SELECT
        service,
        COUNT(*) AS patient_count,
        AVG(satisfaction) AS avg_satisfaction
    FROM patients 
    GROUP BY service
)
SELECT
    service,
    patient_count,
    avg_satisfaction
FROM service_stats
WHERE avg_satisfaction > 75 
ORDER BY patient_count DESC;


-- 2.Use multiple CTEs to break down a complex query into logical steps.
WITH
avg_staff_count AS (
    SELECT
        AVG(staff_count) AS overall_avg
    FROM (
        SELECT service, COUNT(*) AS staff_count
        FROM staff
        GROUP BY service
    ) AS service_staff_totals
),
high_staff_services AS (
    SELECT
        s.service
    FROM staff s
    GROUP BY s.service
    HAVING COUNT(*) > (SELECT overall_avg FROM avg_staff_count)
),
patient_satisfaction_metrics AS (
    SELECT
        service,
        AVG(satisfaction) AS avg_satisfaction
    FROM patients
    GROUP BY service
)
SELECT
    psm.service,
    psm.avg_satisfaction
FROM patient_satisfaction_metrics psm
INNER JOIN high_staff_services hss
    ON psm.service = hss.service
ORDER BY psm.avg_satisfaction DESC;



-- 3.Build a CTE for staff utilization and join it with patient data.
WITH staff_utilization AS (
    SELECT
        service,
        COUNT(*) AS total_staff_count
    FROM staff 
    GROUP BY service
)
SELECT
    p.service,
    p.satisfaction,
    p.age,
    su.total_staff_count,
    CAST(su.total_staff_count AS REAL) / p.age AS staff_age_ratio
FROM patients p
INNER JOIN staff_utilization su
    ON p.service = su.service
ORDER BY su.total_staff_count DESC, p.satisfaction DESC;


### Daily Challenge:

-- **Question:** Create a comprehensive hospital performance dashboard using CTEs. Calculate:
--  1) Service-level metrics (total admissions, refusals, avg satisfaction), 2) Staff
--  metrics per service (total staff, avg weeks present), 3) Patient demographics per
--  service (avg age, count). Then combine all three CTEs to create a final report 
--  showing service name, all calculated metrics, and an overall performance score
--  (weighted average of admission rate and satisfaction). Order by performance score 
--  descending.
WITH
-- 1. Service-Level Metrics (from services_weekly and patients)
service_metrics AS (
    SELECT
        sw.service,
        SUM(sw.patients_admitted) AS total_admitted,
        SUM(sw.patients_refused) AS total_refused,
        CAST(SUM(sw.patients_admitted) AS REAL) * 100 / 
            SUM(sw.patients_admitted + sw.patients_refused) AS admission_rate,
        AVG(p.satisfaction) AS avg_satisfaction
    FROM services_weekly sw
    LEFT JOIN patients p ON sw.service = p.service
    GROUP BY sw.service
),

-- 2. Staff Metrics Per Service (from staff)
staff_metrics AS (
    SELECT
        service,
        COUNT(*) AS total_staff,
        AVG(present) AS avg_weeks_present 
    FROM staff_schedule
    GROUP BY service
),

-- 3. Patient Demographics Per Service (from patients)
patient_demographics AS (
    SELECT
        service,
        COUNT(*) AS patient_count,
        AVG(age) AS avg_age
    FROM patients
    GROUP BY service
)
SELECT
    sm.service,
    -- Service Metrics
    sm.total_admitted,
    sm.total_refused,
    sm.admission_rate,
    sm.avg_satisfaction,
    -- Staff Metrics
    st.total_staff,
    st.avg_weeks_present,
    -- Patient Demographics
    pd.patient_count,
    pd.avg_age,
    (sm.admission_rate * 0.60) + (sm.avg_satisfaction * 0.40) AS overall_performance_score
FROM service_metrics sm
LEFT JOIN staff_metrics st ON sm.service = st.service
LEFT JOIN patient_demographics pd ON sm.service = pd.service
ORDER BY overall_performance_score DESC;