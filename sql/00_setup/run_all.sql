-- Full pipeline in one command: bronze load -> silver load -> silver DQ checks.
-- Gold is a set of views over silver, so it needs no reload.
-- Usage: EXEC etl.run_all;  then check etl.load_log and etl.dq_results.
USE AirbnbDWH;
GO

CREATE OR ALTER PROCEDURE etl.run_all AS
BEGIN
    SET NOCOUNT ON;
    EXEC bronze.load_bronze;
    EXEC silver.load_silver;
    EXEC silver.run_dq_checks;
END;
GO