-- World Layoffs: Exploratory Data Analysis (EDA)

-- Preview cleaned dataset
SELECT *
FROM layoffs_staging2;

-- ==========================================
-- 1. OVERVIEW & EXTREMES
-- ==========================================

-- Maximum single-event layoffs and layoff percentage
SELECT MAX(total_laid_off), MAX(percentage_laid_off)
FROM layoffs_staging2;

-- Companies that laid off 100% of their workforce, ordered by funding raised
SELECT *
FROM layoffs_staging2
WHERE percentage_laid_off = 1
ORDER BY funds_raised_millions DESC;

-- Date range of the dataset
SELECT MIN(`date`), MAX(`date`)
FROM layoffs_staging2;

-- ==========================================
-- 2. LAYOFFS BY CATEGORY
-- ==========================================

-- Total layoffs by company
SELECT company, SUM(total_laid_off) AS total_laid_off
FROM layoffs_staging2
GROUP BY company
ORDER BY 2 DESC;

-- Total layoffs by industry
SELECT industry, SUM(total_laid_off) AS total_laid_off
FROM layoffs_staging2
GROUP BY industry
ORDER BY 2 DESC;

-- Total layoffs by country
SELECT country, SUM(total_laid_off) AS total_laid_off
FROM layoffs_staging2
GROUP BY country
ORDER BY 2 DESC;

-- Total layoffs by funding stage
SELECT stage, SUM(total_laid_off) AS total_laid_off
FROM layoffs_staging2
GROUP BY stage
ORDER BY 2 DESC;

-- Average layoff percentage by company
SELECT company, AVG(percentage_laid_off) AS avg_percentage_laid_off
FROM layoffs_staging2
GROUP BY company
ORDER BY 2 DESC;

-- ==========================================
-- 3. TIME-SERIES & ROLLING TOTALS
-- ==========================================

-- Total layoffs by year
SELECT YEAR(`date`) AS `year`, SUM(total_laid_off) AS total_laid_off
FROM layoffs_staging2
WHERE YEAR(`date`) IS NOT NULL
GROUP BY YEAR(`date`)
ORDER BY 1 DESC;

-- Total layoffs by month (YYYY-MM)
SELECT SUBSTRING(`date`, 1, 7) AS `month`, SUM(total_laid_off) AS total_laid_off
FROM layoffs_staging2
WHERE SUBSTRING(`date`, 1, 7) IS NOT NULL
GROUP BY `month`
ORDER BY 1 ASC;

-- Monthly rolling total of layoffs
WITH rolling_total AS (
    SELECT SUBSTRING(`date`, 1, 7) AS `month`, SUM(total_laid_off) AS total_off
    FROM layoffs_staging2
    WHERE SUBSTRING(`date`, 1, 7) IS NOT NULL
    GROUP BY `month`
)
SELECT `month`,
       total_off,
       SUM(total_off) OVER (ORDER BY `month`) AS rolling_total
FROM rolling_total;

-- ==========================================
-- 4. TOP COMPANIES BY YEAR
-- ==========================================

-- Total layoffs per company per year
SELECT company, YEAR(`date`) AS `year`, SUM(total_laid_off) AS total_laid_off
FROM layoffs_staging2
GROUP BY company, YEAR(`date`)
ORDER BY 3 DESC;

-- Top 5 companies with the highest layoffs each year
WITH company_year (company, years, total_laid_off) AS (
    SELECT company, YEAR(`date`), SUM(total_laid_off)
    FROM layoffs_staging2
    GROUP BY company, YEAR(`date`)
),
company_year_rank AS (
    SELECT *,
           DENSE_RANK() OVER (PARTITION BY years ORDER BY total_laid_off DESC) AS ranking
    FROM company_year
    WHERE years IS NOT NULL
)
SELECT *
FROM company_year_rank
WHERE ranking <= 5; 

-- ==========================================
-- 5. ADDITIONAL INSIGHTS (BEYOND TUTORIAL)
-- ==========================================

-- Top 3 industries with the highest layoffs each year
WITH industry_year (industry, years, total_laid_off) AS (
    SELECT industry, YEAR(`date`), SUM(total_laid_off)
    FROM layoffs_staging2
    WHERE industry IS NOT NULL
    GROUP BY industry, YEAR(`date`)
),
industry_year_rank AS (
    SELECT *,
           DENSE_RANK() OVER (PARTITION BY years ORDER BY total_laid_off DESC) AS ranking
    FROM industry_year
    WHERE years IS NOT NULL
)
SELECT *
FROM industry_year_rank
WHERE ranking <= 3;

-- Percentage of total global layoffs contributed by each country (Top 10)
SELECT country,
       SUM(total_laid_off) AS total_laid_off,
       ROUND(SUM(total_laid_off) * 100.0 / (SELECT SUM(total_laid_off) FROM layoffs_staging2), 2) AS pct_of_global_layoffs
FROM layoffs_staging2
WHERE total_laid_off IS NOT NULL
GROUP BY country
ORDER BY total_laid_off DESC
LIMIT 10;

-- Layoff severity by funding stage (companies that closed vs. total events)
SELECT stage,
       COUNT(*) AS total_layoff_events,
       SUM(CASE WHEN percentage_laid_off = 1 THEN 1 ELSE 0 END) AS full_shutdowns,
       SUM(total_laid_off) AS total_laid_off
FROM layoffs_staging2
WHERE stage IS NOT NULL
GROUP BY stage
ORDER BY total_laid_off DESC;