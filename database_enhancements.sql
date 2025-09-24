-- Database Enhancements for Comprehensive Billing System
-- Run these SQL commands to enhance your database

-- 1. Create billing activity log table for audit trail
CREATE TABLE IF NOT EXISTS `tbl_billing_activity_log` (
  `log_id` int(11) NOT NULL AUTO_INCREMENT,
  `billing_id` int(11) DEFAULT NULL,
  `invoice_id` int(11) DEFAULT NULL,
  `employee_id` int(11) DEFAULT NULL,
  `activity_type` varchar(50) NOT NULL,
  `activity_data` text DEFAULT NULL,
  `created_at` datetime DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`log_id`),
  KEY `fk_billing_activity_billing` (`billing_id`),
  KEY `fk_billing_activity_invoice` (`invoice_id`),
  KEY `fk_billing_activity_employee` (`employee_id`),
  CONSTRAINT `fk_billing_activity_billing` FOREIGN KEY (`billing_id`) REFERENCES `tbl_billing` (`billing_id`) ON DELETE CASCADE,
  CONSTRAINT `fk_billing_activity_invoice` FOREIGN KEY (`invoice_id`) REFERENCES `tbl_invoice` (`invoice_id`) ON DELETE CASCADE,
  CONSTRAINT `fk_billing_activity_employee` FOREIGN KEY (`employee_id`) REFERENCES `tbl_employee` (`employee_id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- 2. Add created_at timestamp to booking_charges table for tracking
ALTER TABLE `tbl_booking_charges` 
ADD COLUMN `created_at` datetime DEFAULT CURRENT_TIMESTAMP AFTER `booking_charges_total`;

-- 3. Add updated_at timestamp to booking_charges table
ALTER TABLE `tbl_booking_charges` 
ADD COLUMN `updated_at` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP AFTER `created_at`;

-- 4. Create index for better performance on billing queries
CREATE INDEX `idx_billing_booking_date` ON `tbl_billing` (`booking_id`, `billing_dateandtime`);
CREATE INDEX `idx_booking_charges_room` ON `tbl_booking_charges` (`booking_room_id`, `created_at`);
CREATE INDEX `idx_booking_room_booking` ON `tbl_booking_room` (`booking_id`, `roomnumber_id`);

-- 5. Add invoice number generation (if not exists)
ALTER TABLE `tbl_invoice` 
ADD COLUMN `invoice_number` varchar(50) DEFAULT NULL AFTER `invoice_id`;

-- 6. Create function to generate unique invoice numbers
DELIMITER //
CREATE FUNCTION IF NOT EXISTS generate_invoice_number() RETURNS VARCHAR(50)
READS SQL DATA
DETERMINISTIC
BEGIN
    DECLARE invoice_num VARCHAR(50);
    DECLARE year_part VARCHAR(4);
    DECLARE month_part VARCHAR(2);
    DECLARE day_part VARCHAR(2);
    DECLARE sequence_num INT;
    
    SET year_part = YEAR(NOW());
    SET month_part = LPAD(MONTH(NOW()), 2, '0');
    SET day_part = LPAD(DAY(NOW()), 2, '0');
    
    -- Get next sequence number for today
    SELECT COALESCE(MAX(CAST(SUBSTRING(invoice_number, -3) AS UNSIGNED)), 0) + 1
    INTO sequence_num
    FROM tbl_invoice 
    WHERE invoice_number LIKE CONCAT('INV', year_part, month_part, day_part, '%');
    
    SET invoice_num = CONCAT('INV', year_part, month_part, day_part, LPAD(sequence_num, 3, '0'));
    
    RETURN invoice_num;
END//
DELIMITER ;

-- 7. Add trigger to auto-generate invoice numbers
DELIMITER //
CREATE TRIGGER IF NOT EXISTS tr_invoice_number_generation
BEFORE INSERT ON tbl_invoice
FOR EACH ROW
BEGIN
    IF NEW.invoice_number IS NULL OR NEW.invoice_number = '' THEN
        SET NEW.invoice_number = generate_invoice_number();
    END IF;
END//
DELIMITER ;

-- 8. Add validation constraints
ALTER TABLE `tbl_billing` 
ADD CONSTRAINT `chk_billing_amounts` CHECK (`billing_total_amount` >= 0 AND `billing_balance` >= 0);

ALTER TABLE `tbl_invoice` 
ADD CONSTRAINT `chk_invoice_amount` CHECK (`invoice_total_amount` >= 0);

-- 9. Create view for comprehensive billing summary
CREATE OR REPLACE VIEW `vw_comprehensive_billing_summary` AS
SELECT 
    b.booking_id,
    b.reference_no,
    COALESCE(CONCAT(c.customers_fname, ' ', c.customers_lname),
             CONCAT(w.customers_walk_in_fname, ' ', w.customers_walk_in_lname)) AS customer_name,
    b.booking_checkin_dateandtime,
    b.booking_checkout_dateandtime,
    bi.billing_id,
    bi.billing_total_amount,
    bi.billing_balance,
    bi.billing_downpayment,
    bi.billing_vat,
    i.invoice_id,
    i.invoice_number,
    i.invoice_date,
    i.invoice_time,
    i.invoice_total_amount,
    i.invoice_status_id,
    ist.invoice_status,
    pm.payment_method_name,
    e.employee_fname,
    e.employee_lname,
    CASE 
        WHEN i.invoice_id IS NOT NULL THEN 'Invoiced'
        WHEN bi.billing_id IS NOT NULL THEN 'Billed'
        ELSE 'Pending'
    END AS billing_status
FROM tbl_booking b
LEFT JOIN tbl_customers c ON b.customers_id = c.customers_id
LEFT JOIN tbl_customers_walk_in w ON b.customers_walk_in_id = w.customers_walk_in_id
LEFT JOIN tbl_billing bi ON b.booking_id = bi.booking_id
LEFT JOIN tbl_invoice i ON bi.billing_id = i.billing_id
LEFT JOIN tbl_invoice_status ist ON i.invoice_status_id = ist.invoice_status_id
LEFT JOIN tbl_payment_method pm ON i.payment_method_id = pm.payment_method_id
LEFT JOIN tbl_employee e ON i.employee_id = e.employee_id
ORDER BY b.booking_created_at DESC;

-- 10. Create stored procedure for comprehensive billing calculation
DELIMITER //
CREATE PROCEDURE IF NOT EXISTS sp_calculate_comprehensive_billing(
    IN p_booking_id INT,
    IN p_discount_id INT DEFAULT NULL,
    IN p_vat_rate DECIMAL(5,4) DEFAULT 0.12,
    IN p_downpayment DECIMAL(10,2) DEFAULT 0
)
BEGIN
    DECLARE v_room_total DECIMAL(10,2) DEFAULT 0;
    DECLARE v_charge_total DECIMAL(10,2) DEFAULT 0;
    DECLARE v_subtotal DECIMAL(10,2) DEFAULT 0;
    DECLARE v_discount_amount DECIMAL(10,2) DEFAULT 0;
    DECLARE v_amount_after_discount DECIMAL(10,2) DEFAULT 0;
    DECLARE v_vat_amount DECIMAL(10,2) DEFAULT 0;
    DECLARE v_final_total DECIMAL(10,2) DEFAULT 0;
    DECLARE v_balance DECIMAL(10,2) DEFAULT 0;
    DECLARE v_room_count INT DEFAULT 0;
    DECLARE v_charge_count INT DEFAULT 0;
    
    -- Calculate room charges
    SELECT 
        COALESCE(SUM(rt.roomtype_price), 0),
        COUNT(br.booking_room_id)
    INTO v_room_total, v_room_count
    FROM tbl_booking_room br
    JOIN tbl_roomtype rt ON br.roomtype_id = rt.roomtype_id
    WHERE br.booking_id = p_booking_id;
    
    -- Calculate additional charges
    SELECT 
        COALESCE(SUM(bc.booking_charges_price * bc.booking_charges_quantity), 0),
        COUNT(bc.booking_charges_id)
    INTO v_charge_total, v_charge_count
    FROM tbl_booking_charges bc
    JOIN tbl_booking_room br ON bc.booking_room_id = br.booking_room_id
    WHERE br.booking_id = p_booking_id;
    
    -- Calculate subtotal
    SET v_subtotal = v_room_total + v_charge_total;
    
    -- Apply discount if provided
    IF p_discount_id IS NOT NULL THEN
        SELECT 
            CASE 
                WHEN discounts_percentage IS NOT NULL THEN v_subtotal * (discounts_percentage / 100)
                ELSE discounts_amount
            END
        INTO v_discount_amount
        FROM tbl_discounts 
        WHERE discounts_id = p_discount_id;
        
        IF v_discount_amount IS NULL THEN
            SET v_discount_amount = 0;
        END IF;
    END IF;
    
    -- Calculate amount after discount
    SET v_amount_after_discount = v_subtotal - v_discount_amount;
    
    -- Calculate VAT
    SET v_vat_amount = v_amount_after_discount * p_vat_rate;
    
    -- Calculate final total
    SET v_final_total = v_amount_after_discount + v_vat_amount;
    
    -- Calculate balance after downpayment
    SET v_balance = v_final_total - p_downpayment;
    
    -- Return results
    SELECT 
        v_room_total AS room_total,
        v_charge_total AS charge_total,
        v_subtotal AS subtotal,
        v_discount_amount AS discount_amount,
        v_amount_after_discount AS amount_after_discount,
        v_vat_amount AS vat_amount,
        v_final_total AS final_total,
        p_downpayment AS downpayment,
        v_balance AS balance,
        v_room_count AS room_count,
        v_charge_count AS charge_count;
        
END//
DELIMITER ;

-- 11. Insert sample discount data (if needed)
INSERT IGNORE INTO `tbl_discounts` (`discounts_id`, `discounts_name`, `discounts_percentage`, `discounts_amount`, `discounts_description`) VALUES
(1, 'Senior Citizen Discount', 20.00, NULL, '20% discount for senior citizens'),
(2, 'Early Bird Discount', NULL, 500.00, 'Fixed ₱500 discount for early bookings'),
(3, 'Group Discount', 15.00, NULL, '15% discount for group bookings (5+ rooms)'),
(4, 'Loyalty Discount', 10.00, NULL, '10% discount for returning customers');

-- 12. Add comments to existing tables for documentation
ALTER TABLE `tbl_billing` COMMENT = 'Comprehensive billing information with VAT, discounts, and downpayment tracking';
ALTER TABLE `tbl_invoice` COMMENT = 'Invoice records linked to billing with comprehensive financial tracking';
ALTER TABLE `tbl_booking_charges` COMMENT = 'Additional charges for bookings with timestamps for audit trail';
