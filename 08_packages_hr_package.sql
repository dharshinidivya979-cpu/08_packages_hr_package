-- =====================================================================
-- MODULE 08 : PACKAGES  (MySQL has no PACKAGE object -> emulated)
-- MINI PROJECT : HR Package  (hr_pkg)
-- How a package is emulated in MySQL:
--   Package specification  -> list of public routine names (comment + information_schema)
--   Package body           -> procedures/functions with the same prefix  hr_pkg_
--   Package variables      -> session variables  @hr_pkg_...  set by hr_pkg_init()
--   Private routine        -> routine whose use is restricted by GRANT EXECUTE
--   Package schema         -> one database per package (m8_hr_db)
-- =====================================================================
SET SQL_SAFE_UPDATES = 0;
DROP DATABASE IF EXISTS m8_hr_db;
CREATE DATABASE m8_hr_db;
USE m8_hr_db;

CREATE TABLE employees (
    emp_id     INT PRIMARY KEY AUTO_INCREMENT,
    emp_name   VARCHAR(50) NOT NULL,
    dept       VARCHAR(30) NOT NULL,
    salary     DECIMAL(10,2) NOT NULL,
    hire_date  DATE NOT NULL
);

CREATE TABLE salary_history (
    hist_id     INT PRIMARY KEY AUTO_INCREMENT,
    emp_id      INT,
    old_salary  DECIMAL(10,2),
    new_salary  DECIMAL(10,2),
    changed_on  TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ---------------------------------------------------------------------
-- PACKAGE SPECIFICATION (public interface) - documentation
--   PROCEDURE hr_pkg_init()
--   PROCEDURE hr_pkg_hire(name, dept, salary, OUT status)
--   PROCEDURE hr_pkg_give_raise(emp_id, percent, OUT status)
--   PROCEDURE hr_pkg_dept_report(dept)
--   FUNCTION  hr_pkg_dept_avg(dept)
--   FUNCTION  hr_pkg_validate_salary(salary)      <- private helper
-- ---------------------------------------------------------------------

DELIMITER $$

-- ---------------------------------------------------------------------
-- PACKAGE BODY
-- ---------------------------------------------------------------------

-- Package variables + initialization section
CREATE PROCEDURE hr_pkg_init()
BEGIN
    SET @hr_pkg_min_salary     = 15000;
    SET @hr_pkg_max_raise_pct  = 20;
    SET @hr_pkg_company        = 'Demo Company';
    SELECT @hr_pkg_company AS company, @hr_pkg_min_salary AS min_salary,
           @hr_pkg_max_raise_pct AS max_raise_percent;
END$$

-- Private helper function
CREATE FUNCTION hr_pkg_validate_salary(p_salary DECIMAL(10,2))
RETURNS TINYINT
READS SQL DATA
BEGIN
    RETURN IF(p_salary >= IFNULL(@hr_pkg_min_salary, 0), 1, 0);
END$$

-- Public function
CREATE FUNCTION hr_pkg_dept_avg(p_dept VARCHAR(30))
RETURNS DECIMAL(10,2)
READS SQL DATA
BEGIN
    DECLARE v_avg DECIMAL(10,2);
    SELECT AVG(salary) INTO v_avg FROM employees WHERE dept = p_dept;
    RETURN IFNULL(ROUND(v_avg, 2), 0);
END$$

-- Public procedure : hire
CREATE PROCEDURE hr_pkg_hire(IN p_name VARCHAR(50), IN p_dept VARCHAR(30),
                             IN p_salary DECIMAL(10,2), OUT p_status VARCHAR(100))
BEGIN
    IF hr_pkg_validate_salary(p_salary) = 0 THEN
        SET p_status = CONCAT('REJECTED: salary below minimum ', IFNULL(@hr_pkg_min_salary, 0));
    ELSE
        INSERT INTO employees (emp_name, dept, salary, hire_date)
        VALUES (p_name, p_dept, p_salary, CURDATE());
        SET p_status = CONCAT('HIRED: emp_id = ', LAST_INSERT_ID());
    END IF;
END$$

-- Public procedure : raise
CREATE PROCEDURE hr_pkg_give_raise(IN p_emp_id INT, IN p_pct DECIMAL(5,2), OUT p_status VARCHAR(100))
BEGIN
    DECLARE v_old DECIMAL(10,2);
    DECLARE v_new DECIMAL(10,2);

    SELECT salary INTO v_old FROM employees WHERE emp_id = p_emp_id;

    IF v_old IS NULL THEN
        SET p_status = 'FAILED: employee not found';
    ELSEIF p_pct <= 0 OR p_pct > IFNULL(@hr_pkg_max_raise_pct, 0) THEN
        SET p_status = CONCAT('FAILED: raise must be between 0 and ', IFNULL(@hr_pkg_max_raise_pct, 0), ' percent');
    ELSE
        SET v_new = ROUND(v_old + (v_old * p_pct / 100), 2);
        UPDATE employees SET salary = v_new WHERE emp_id = p_emp_id;
        INSERT INTO salary_history (emp_id, old_salary, new_salary) VALUES (p_emp_id, v_old, v_new);
        SET p_status = CONCAT('RAISED: ', v_old, ' -> ', v_new);
    END IF;
END$$

-- Public procedure : report
CREATE PROCEDURE hr_pkg_dept_report(IN p_dept VARCHAR(30))
BEGIN
    SELECT emp_id, emp_name, salary, hire_date,
           hr_pkg_dept_avg(p_dept) AS dept_average
    FROM employees
    WHERE dept = p_dept
    ORDER BY salary DESC;
END$$

DELIMITER ;

-- ---------------------------------------------------------------------
-- EXECUTING PACKAGE PROCEDURES  (like  hr_pkg.hire(...) in Oracle)
-- ---------------------------------------------------------------------
CALL hr_pkg_init();

CALL hr_pkg_hire('Ravi',    'IT', 40000, @st); SELECT @st AS result;
CALL hr_pkg_hire('Anitha',  'IT', 52000, @st); SELECT @st AS result;
CALL hr_pkg_hire('Kumar',   'HR', 30000, @st); SELECT @st AS result;
CALL hr_pkg_hire('Intern',  'IT', 8000,  @st); SELECT @st AS result;      -- rejected

CALL hr_pkg_give_raise(1, 10, @st); SELECT @st AS result;                 -- ok
CALL hr_pkg_give_raise(2, 50, @st); SELECT @st AS result;                 -- over max
CALL hr_pkg_give_raise(99, 5, @st); SELECT @st AS result;                 -- not found

CALL hr_pkg_dept_report('IT');
SELECT hr_pkg_dept_avg('IT') AS it_average, hr_pkg_dept_avg('HR') AS hr_average;

-- Package variable can be changed and used by every package routine in the session
SET @hr_pkg_min_salary = 35000;
CALL hr_pkg_hire('Temp', 'HR', 30000, @st); SELECT @st AS result;         -- now rejected

SELECT * FROM salary_history;

-- ---------------------------------------------------------------------
-- "PACKAGE SPECIFICATION" view : list everything in the package
-- ---------------------------------------------------------------------
SELECT ROUTINE_TYPE AS type, ROUTINE_NAME AS name
FROM information_schema.ROUTINES
WHERE ROUTINE_SCHEMA = 'm8_hr_db' AND ROUTINE_NAME LIKE 'hr_pkg%'
ORDER BY ROUTINE_TYPE, ROUTINE_NAME;

-- ---------------------------------------------------------------------
-- ADVANTAGES (for the video): grouping, naming, shared variables,
-- one place to grant access:  GRANT EXECUTE ON m8_hr_db.* TO 'user'@'host';
-- ---------------------------------------------------------------------
