-- ============================================================================
-- Advanced SQL for the Charlottesville restaurant review app.
--
-- The assignment requires at least TWO different advanced command types. This
-- file provides THREE:
--   1. CHECK constraints      -- defined in schema.sql (rating, price, lat/lon,
--                                day_of_week, open/close bounds).
--   2. TRIGGERS               -- below (Meal lifecycle + minimum-cuisine rule).
--   3. STORED PROCEDURES      -- below (atomic add-restaurant, add-review,
--                                restaurant summary).
--
-- MySQL does not implement SQL-standard ASSERTION, so the equivalent
-- cross-row business rules are enforced here with triggers and procedures.
--
-- NOTE for Google Cloud SQL: creating triggers/functions may require the
-- instance flag  log_bin_trust_function_creators = On  (set it in the
-- Cloud SQL instance Flags, or run  SET GLOBAL log_bin_trust_function_creators=1
-- if you have the privilege). Stored procedures do not need the flag.
-- ============================================================================

DROP TRIGGER IF EXISTS trg_favmeal_before_insert;
DROP TRIGGER IF EXISTS trg_favmeal_after_delete;
DROP TRIGGER IF EXISTS trg_serves_before_delete;
DROP PROCEDURE IF EXISTS add_restaurant_with_cuisine;
DROP PROCEDURE IF EXISTS add_review;
DROP PROCEDURE IF EXISTS get_restaurant_summary;

DELIMITER $$

-- ----------------------------------------------------------------------------
-- TRIGGER 1: Meal is created the first time a dish is favorited.
-- The design states a Meal row is created the first time a user favorites that
-- dish. This BEFORE INSERT trigger auto-creates the (restaurant_id, meal_name)
-- Meal row if it does not yet exist, so the foreign key on Favorites_Meal is
-- satisfied and the app does not have to insert the Meal separately.
-- ----------------------------------------------------------------------------
CREATE TRIGGER trg_favmeal_before_insert
BEFORE INSERT ON Favorites_Meal
FOR EACH ROW
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM Meal
        WHERE restaurant_id = NEW.restaurant_id
          AND meal_name = NEW.meal_name
    ) THEN
        INSERT INTO Meal (restaurant_id, meal_name)
        VALUES (NEW.restaurant_id, NEW.meal_name);
    END IF;
END$$

-- ----------------------------------------------------------------------------
-- TRIGGER 2: A dish with no remaining favorites disappears.
-- The design states dishes with no favorites left are hidden and a Meal only
-- exists because users favorite it. When the last favorite for a dish is
-- removed, this AFTER DELETE trigger deletes the now-orphaned Meal row.
-- ----------------------------------------------------------------------------
CREATE TRIGGER trg_favmeal_after_delete
AFTER DELETE ON Favorites_Meal
FOR EACH ROW
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM Favorites_Meal
        WHERE restaurant_id = OLD.restaurant_id
          AND meal_name = OLD.meal_name
    ) THEN
        DELETE FROM Meal
        WHERE restaurant_id = OLD.restaurant_id
          AND meal_name = OLD.meal_name;
    END IF;
END$$

-- ----------------------------------------------------------------------------
-- TRIGGER 3: Every restaurant must keep at least one cuisine.
-- The design gives Serves total participation on the Restaurant side (every
-- restaurant serves >= 1 cuisine). This BEFORE DELETE trigger blocks removing
-- a restaurant's last cuisine by raising an error. Deleting a whole restaurant
-- still works: MySQL does not fire triggers for foreign-key CASCADE actions, so
-- this guard applies only to direct DELETEs issued by the app (query 7.6).
-- ----------------------------------------------------------------------------
CREATE TRIGGER trg_serves_before_delete
BEFORE DELETE ON Serves
FOR EACH ROW
BEGIN
    IF (SELECT COUNT(*) FROM Serves
        WHERE restaurant_id = OLD.restaurant_id) <= 1
       AND EXISTS (SELECT 1 FROM Restaurant
                   WHERE restaurant_id = OLD.restaurant_id) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'A restaurant must serve at least one cuisine.';
    END IF;
END$$

-- ----------------------------------------------------------------------------
-- PROCEDURE 1: Add a restaurant with a cuisine, atomically.
-- Enforces the business rule that a new restaurant must have at least one
-- cuisine by inserting the Restaurant, its Cuisine (creating the Cuisine row if
-- new), and the Serves link in a single transaction. Optionally records the
-- submitting user in adds_restaurant. Returns the new restaurant_id.
-- ----------------------------------------------------------------------------
CREATE PROCEDURE add_restaurant_with_cuisine(
    IN  p_name        VARCHAR(200),
    IN  p_street      VARCHAR(255),
    IN  p_city        VARCHAR(100),
    IN  p_state       VARCHAR(100),
    IN  p_zip         VARCHAR(20),
    IN  p_phone       VARCHAR(30),
    IN  p_lat         DECIMAL(9,6),
    IN  p_lon         DECIMAL(10,6),
    IN  p_price       TINYINT,
    IN  p_cuisine     VARCHAR(100),
    IN  p_user_id     INT,           -- NULL for imported/public restaurants
    OUT p_restaurant_id INT
)
BEGIN
    DECLARE v_cuisine_id INT;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    INSERT INTO Restaurant (name, street, city, state, zip_code, phone,
                            latitude, longitude, price_range)
    VALUES (p_name, p_street, p_city, p_state, p_zip, p_phone,
            p_lat, p_lon, p_price);
    SET p_restaurant_id = LAST_INSERT_ID();

    -- Find or create the cuisine.
    SELECT cuisine_id INTO v_cuisine_id
    FROM Cuisine WHERE cuisine_name = p_cuisine;
    IF v_cuisine_id IS NULL THEN
        INSERT INTO Cuisine (cuisine_name) VALUES (p_cuisine);
        SET v_cuisine_id = LAST_INSERT_ID();
    END IF;

    INSERT INTO Serves (restaurant_id, cuisine_id)
    VALUES (p_restaurant_id, v_cuisine_id);

    IF p_user_id IS NOT NULL THEN
        INSERT INTO adds_restaurant (restaurant_id, user_id, add_date)
        VALUES (p_restaurant_id, p_user_id, CURDATE());
    END IF;

    COMMIT;
END$$

-- ----------------------------------------------------------------------------
-- PROCEDURE 2: Post a review with validation.
-- Rejects reviews for a nonexistent restaurant or user with a clear message
-- (beyond what the foreign keys report) and stamps today's date.
-- ----------------------------------------------------------------------------
CREATE PROCEDURE add_review(
    IN  p_user_id       INT,
    IN  p_restaurant_id INT,
    IN  p_rating        TINYINT,
    IN  p_title         VARCHAR(200),
    IN  p_body          TEXT,
    OUT p_review_id     INT
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM `User` WHERE user_id = p_user_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Unknown user.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM Restaurant WHERE restaurant_id = p_restaurant_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Unknown restaurant.';
    END IF;

    INSERT INTO Review (user_id, restaurant_id, rating, review_date, title, body)
    VALUES (p_user_id, p_restaurant_id, p_rating, CURDATE(), p_title, p_body);
    SET p_review_id = LAST_INSERT_ID();
END$$

-- ----------------------------------------------------------------------------
-- PROCEDURE 3: Restaurant summary with all derived attributes.
-- Bundles the detail-page statistics (avg_rating, review_count,
-- favorite_count) that the schema deliberately does not store.
-- ----------------------------------------------------------------------------
CREATE PROCEDURE get_restaurant_summary(IN p_restaurant_id INT)
BEGIN
    SELECT r.restaurant_id, r.name, r.price_range,
           ROUND(AVG(rv.rating), 2)              AS avg_rating,
           COUNT(DISTINCT rv.review_id)          AS review_count,
           (SELECT COUNT(*) FROM Favorites_Restaurant
            WHERE restaurant_id = r.restaurant_id) AS favorite_count
    FROM Restaurant r
    LEFT JOIN Review rv ON rv.restaurant_id = r.restaurant_id
    WHERE r.restaurant_id = p_restaurant_id
    GROUP BY r.restaurant_id;
END$$

DELIMITER ;

-- ============================================================================
-- Example calls (used by the app):
--   CALL add_restaurant_with_cuisine('Blue Door','55 Elm St','Charlottesville',
--        'VA','22901','+1 434-555-0170',38.03,-78.48,2,'american',1,@new_id);
--   SELECT @new_id;
--   CALL add_review(1, 2, 5, 'Great', 'Loved it', @rid);  SELECT @rid;
--   CALL get_restaurant_summary(1);
-- ============================================================================
