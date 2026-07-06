USE airport_ops;

-- This view is the SQL-to-ML contract.
-- The Python pipeline expects: airport_code, date, passengers.
SELECT * FROM vw_forecasting_monthly_traffic ORDER BY airport_code, date;
