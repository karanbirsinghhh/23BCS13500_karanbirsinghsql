-- Create Table
CREATE TABLE FeePayments (
    payment_id INT PRIMARY KEY,
    student_name VARCHAR(100) NOT NULL,
    amount DECIMAL(10,2) CHECK (amount > 0),
    payment_date DATE NOT NULL
);

-------------------------------------------------
-- PART A: Insert Multiple Fee Payments in a Transaction
-------------------------------------------------
START TRANSACTION;

INSERT INTO FeePayments VALUES (1, 'Ashish', 5000.00, '2024-06-01');
INSERT INTO FeePayments VALUES (2, 'Smaran', 4500.00, '2024-06-02');
INSERT INTO FeePayments VALUES (3, 'Vaibhav', 5500.00, '2024-06-03');

COMMIT;

SELECT * FROM FeePayments;
-- ✅ All 3 records should be inserted successfully.

-------------------------------------------------
-- PART B: Demonstrate ROLLBACK for Failed Payment Insertion
-------------------------------------------------
START TRANSACTION;

-- First valid insert
INSERT INTO FeePayments VALUES (4, 'Kiran', 4800.00, '2024-06-05');

-- This will FAIL due to duplicate payment_id (1) and negative amount
INSERT INTO FeePayments VALUES (1, 'Ashish', -1000.00, '2024-06-06');

-- Rollback entire transaction
ROLLBACK;

SELECT * FROM FeePayments;
-- ✅ Only first 3 records remain (no Kiran, because rollback undid it).

-------------------------------------------------
-- PART C: Simulate Partial Failure (NULL name)
-------------------------------------------------
START TRANSACTION;

-- Valid insert
INSERT INTO FeePayments VALUES (5, 'Sneha', 4700.00, '2024-06-08');

-- Invalid insert (NULL student_name → violates NOT NULL)
INSERT INTO FeePayments VALUES (6, NULL, 4900.00, '2024-06-09');

ROLLBACK;

SELECT * FROM FeePayments;
-- ✅ Still only first 3 records exist (rollback removed Sneha).

-------------------------------------------------
-- PART D: Verify ACID Compliance
-------------------------------------------------
-- Atomicity: All or nothing (shown in B & C)
-- Consistency: Constraints ensure valid data
-- Isolation: Run two sessions inserting at same time (DB ensures correctness)
-- Durability: Committed data (Part A) persists permanently

-- Final committed state
SELECT * FROM FeePayments;
-- ================================================
-- Part A: Prevent Duplicate Enrollments
-- ================================================

-- Drop and create table with UNIQUE constraint
DROP TABLE IF EXISTS StudentEnrollments;

CREATE TABLE StudentEnrollments (
    enrollment_id INT PRIMARY KEY AUTO_INCREMENT,
    student_name VARCHAR(100),
    course_id VARCHAR(10),
    enrollment_date DATE,
    UNIQUE(student_name, course_id)
);

-- Insert initial data
INSERT INTO StudentEnrollments (student_name, course_id, enrollment_date)
VALUES 
('Ashish', 'CSE101', '2024-07-01'),
('Smaran', 'CSE102', '2024-07-01'),
('Vaibhav', 'CSE101', '2024-07-01');

-- Simulate concurrent insert (User A succeeds, User B fails)
START TRANSACTION;
INSERT INTO StudentEnrollments (student_name, course_id, enrollment_date)
VALUES ('Ashish', 'CSE101', '2024-07-01'); -- succeeds
COMMIT;

START TRANSACTION;
INSERT INTO StudentEnrollments (student_name, course_id, enrollment_date)
VALUES ('Ashish', 'CSE101', '2024-07-01'); -- fails due to UNIQUE constraint
ROLLBACK;

-- ================================================
-- Part B: Use SELECT FOR UPDATE to Lock Row
-- ================================================

-- User A locks the row
START TRANSACTION;
SELECT * 
FROM StudentEnrollments
WHERE student_name = 'Ashish' AND course_id = 'CSE101'
FOR UPDATE;

-- Simulate processing (update the row)
UPDATE StudentEnrollments
SET enrollment_date = '2024-08-01'
WHERE student_name = 'Ashish' AND course_id = 'CSE101';

-- Do not commit yet: row is still locked
-- User B trying to update the same row will be blocked
-- In another session, run:
-- START TRANSACTION;
-- UPDATE StudentEnrollments SET enrollment_date = '2024-08-15'
-- WHERE student_name = 'Ashish' AND course_id = 'CSE101';
-- COMMIT;

COMMIT; -- now lock released

-- ================================================
-- Part C: Demonstrate Consistency with Row-Level Locking
-- ================================================

-- User A locks and updates first
START TRANSACTION;
SELECT * FROM StudentEnrollments WHERE enrollment_id = 1 FOR UPDATE;
UPDATE StudentEnrollments SET enrollment_date = '2024-07-05' WHERE enrollment_id = 1;
COMMIT;

-- User B waits for lock and then updates
START TRANSACTION;
SELECT * FROM StudentEnrollments WHERE enrollment_id = 1 FOR UPDATE;
UPDATE StudentEnrollments SET enrollment_date = '2024-07-10' WHERE enrollment_id = 1;
COMMIT;

-- Check final state
SELECT * FROM StudentEnrollments;
