-- Advanced SQL for Cville Eats: triggers and stored procedures.
-- (CHECK constraints are a third advanced type, defined in schema.sql.)
-- On Cloud SQL, creating these needs the flag log_bin_trust_function_creators = On.

DROP TRIGGER IF EXISTS trg_favmeal_before_insert;
DROP TRIGGER IF EXISTS trg_favmeal_after_delete;
DROP TRIGGER IF EXISTS trg_serves_before_delete;
DROP PROCEDURE IF EXISTS add_restaurant_with_cuisine;
DROP PROCEDURE IF EXISTS add_review;
DROP PROCEDURE IF EXISTS get_restaurant_summary;

DELIMITER $$

-- A Meal is created the first time a dish is favorited.
CREATE TRIGGER trg_favmeal_before_insert
BEFORE INSERT ON Favorites_Meal
FOR EACH ROW
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM Meal
        WHERE restaurant_id = NEW.restaurant_id AND meal_name = NEW.meal_name
    ) THEN
        INSERT INTO Meal (restaurant_id, meal_name)
        VALUES (NEW.restaurant_id, NEW.meal_name);
    END IF;
END$$

-- A dish with no remaining favorites is removed.
CREATE TRIGGER trg_favmeal_after_delete
AFTER DELETE ON Favorites_Meal
FOR EACH ROW
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM Favorites_Meal
        WHERE restaurant_id = OLD.restaurant_id AND meal_name = OLD.meal_name
    ) THEN
        DELETE FROM Meal
        WHERE restaurant_id = OLD.restaurant_id AND meal_name = OLD.meal_name;
    END IF;
END$$

-- Every restaurant must keep at least one cuisine (Serves total participation).
-- Full-restaurant deletes still work: MySQL skips triggers on FK cascade.
CREATE TRIGGER trg_serves_before_delete
BEFORE DELETE ON Serves
FOR EACH ROW
BEGIN
    IF (SELECT COUNT(*) FROM Serves WHERE restaurant_id = OLD.restaurant_id) <= 1
       AND EXISTS (SELECT 1 FROM Restaurant WHERE restaurant_id = OLD.restaurant_id) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'A restaurant must serve at least one cuisine.';
    END IF;
END$$

-- Add a restaurant with a cuisine atomically; optionally record the submitter.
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
    IN  p_user_id     INT,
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

    SELECT cuisine_id INTO v_cuisine_id FROM Cuisine WHERE cuisine_name = p_cuisine;
    IF v_cuisine_id IS NULL THEN
        INSERT INTO Cuisine (cuisine_name) VALUES (p_cuisine);
        SET v_cuisine_id = LAST_INSERT_ID();
    END IF;

    INSERT INTO Serves (restaurant_id, cuisine_id) VALUES (p_restaurant_id, v_cuisine_id);

    IF p_user_id IS NOT NULL THEN
        INSERT INTO adds_restaurant (restaurant_id, user_id, add_date)
        VALUES (p_restaurant_id, p_user_id, CURDATE());
    END IF;

    COMMIT;
END$$

-- Post a review, validating the user and restaurant exist.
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

-- Return a restaurant's derived stats.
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
