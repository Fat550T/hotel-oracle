-- ======================================================================
-- 4) Job quotidien (a executer en HOTEL)
-- Chaque jour a 14h00 : termine les sejours, annule les reservations dont le prix total
-- n'est pas paye le jour d'arrivee, et passe les chambres a OCCUPEE au debut du sejour.
-- Les procedures sont deja dans ton script de tables (maj_reservations_quotidien).
-- ======================================================================
BEGIN
    BEGIN
        DBMS_SCHEDULER.DROP_JOB('JOB_MAJ_RESERVATIONS', TRUE);
    EXCEPTION
        WHEN OTHERS THEN NULL;   -- le job n'existe pas encore
    END;

    DBMS_SCHEDULER.CREATE_JOB(
        job_name        => 'JOB_MAJ_RESERVATIONS',
        job_type        => 'STORED_PROCEDURE',
        job_action      => 'MAJ_RESERVATIONS_QUOTIDIEN',
        start_date      => SYSTIMESTAMP,
        repeat_interval => 'FREQ=DAILY;BYHOUR=14;BYMINUTE=0;BYSECOND=0',
        enabled         => TRUE,
        comments        => 'Terminer les sejours, annuler les reservations dont le prix total n''est pas paye, occuper les chambres');
END;
/

-- Verification : le job doit apparaitre, ENABLED = TRUE, avec sa prochaine execution
SELECT job_name, enabled, state, repeat_interval, next_run_date
FROM USER_SCHEDULER_JOBS
WHERE job_name = 'JOB_MAJ_RESERVATIONS';
