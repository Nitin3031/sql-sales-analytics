-- Read-only SQL Server checks for the bundled fixture.
SET NOCOUNT ON;
IF (SELECT COUNT(*) FROM insight.baskets)<>20595 OR (SELECT COUNT(*) FROM insight.rfm)<>6343
    THROW 51201, 'Basket or paying customer count changed.', 1;
IF (SELECT SUM(eligible) FROM insight.repeat_rate)<>5631 OR
   (SELECT SUM(repeat_buyers) FROM insight.repeat_rate)<>3626
    THROW 51202, 'Repeat purchase totals changed.', 1;
IF (SELECT COUNT(*) FROM insight.cohorts)<>288 OR
   EXISTS (SELECT 1 FROM insight.cohorts WHERE age_month=0 AND active_buyers<>buyers)
    THROW 51203, 'Cohort population mismatch.', 1;
IF (SELECT SUM(sales) FROM insight.segments)<>34263551 OR
   (SELECT SUM(contribution) FROM insight.trade)<>10650365
    THROW 51204, 'Financial totals changed.', 1;
IF (SELECT COUNT(*) FROM insight.monthly WHERE last_year_sales IS NOT NULL)<>12
    THROW 51205, 'Incomplete previous-year comparison.', 1;
PRINT 'All sample analytics checks passed.';
