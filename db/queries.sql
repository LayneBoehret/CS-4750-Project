-- Application SQL for Cville Eats (non-advanced: retrieve, add, update, delete).
-- @vars are bound parameters in the app; set here so each statement runs standalone.

-- Authentication / users

SET @username = 'new_diner7', @password_hash = '$2b$12$examplehashexamplehashexamplehashexamplehashexampleX';
INSERT INTO `User` (username, password_hash) VALUES (@username, @password_hash);

SELECT user_id, username, password_hash FROM `User` WHERE username = @username;

SELECT EXISTS(SELECT 1 FROM `User` WHERE username = @username) AS taken;

SET @user_id = 1, @password_hash = '$2b$12$newhashnewhashnewhashnewhashnewhashnewhashnewhashnewY';
UPDATE `User` SET password_hash = @password_hash WHERE user_id = @user_id;

SET @user_id = 999999;
DELETE FROM `User` WHERE user_id = @user_id;

-- Restaurant search and browse

-- Search by name or cuisine, with price filter and derived rating/review count.
SET @q = 'pizza', @max_price = 4;
SELECT r.restaurant_id, r.name, r.street, r.city, r.price_range,
       ROUND(AVG(rv.rating), 2) AS avg_rating,
       COUNT(DISTINCT rv.review_id) AS review_count
FROM Restaurant r
LEFT JOIN Serves s   ON s.restaurant_id = r.restaurant_id
LEFT JOIN Cuisine c  ON c.cuisine_id = s.cuisine_id
LEFT JOIN Review rv  ON rv.restaurant_id = r.restaurant_id
WHERE (r.name LIKE CONCAT('%', @q, '%') OR c.cuisine_name LIKE CONCAT('%', @q, '%'))
  AND r.price_range <= @max_price
GROUP BY r.restaurant_id
ORDER BY avg_rating DESC, review_count DESC
LIMIT 50;

-- Nearby restaurants: derived distance in miles (haversine).
SET @ref_lat = 38.0293, @ref_lon = -78.4767, @radius_miles = 2.0;
SELECT r.restaurant_id, r.name, r.street, r.price_range,
       ROUND(3958.8 * ACOS(
           COS(RADIANS(@ref_lat)) * COS(RADIANS(r.latitude)) *
           COS(RADIANS(r.longitude) - RADIANS(@ref_lon)) +
           SIN(RADIANS(@ref_lat)) * SIN(RADIANS(r.latitude))
       ), 2) AS distance_miles
FROM Restaurant r
HAVING distance_miles <= @radius_miles
ORDER BY distance_miles ASC
LIMIT 50;

-- Restaurants serving a given cuisine.
SET @cuisine = 'thai';
SELECT r.restaurant_id, r.name, r.city, r.price_range
FROM Restaurant r
JOIN Serves s  ON s.restaurant_id = r.restaurant_id
JOIN Cuisine c ON c.cuisine_id = s.cuisine_id
WHERE c.cuisine_name = @cuisine
ORDER BY r.name;

-- Restaurants open now (day 1-7, time), handling after-midnight closing.
SET @dow = 5, @now = '19:30:00';
SELECT DISTINCT r.restaurant_id, r.name, h.open_time, h.close_time
FROM Restaurant r
JOIN Restaurant_Hours h ON h.restaurant_id = r.restaurant_id
WHERE h.day_of_week = @dow
  AND ( (h.open_time <= h.close_time AND @now BETWEEN h.open_time AND h.close_time)
     OR (h.open_time >  h.close_time AND (@now >= h.open_time OR @now <= h.close_time)) )
ORDER BY r.name;

-- Top-rated restaurants (min 3 reviews).
SELECT r.restaurant_id, r.name,
       ROUND(AVG(rv.rating), 2) AS avg_rating, COUNT(*) AS review_count
FROM Restaurant r
JOIN Review rv ON rv.restaurant_id = r.restaurant_id
GROUP BY r.restaurant_id
HAVING review_count >= 3
ORDER BY avg_rating DESC, review_count DESC
LIMIT 10;

-- Restaurant detail page

SET @restaurant_id = 1;

-- Core record plus derived avg_rating, review_count, favorite_count.
SELECT r.*,
       ROUND((SELECT AVG(rating) FROM Review WHERE restaurant_id = r.restaurant_id), 2) AS avg_rating,
       (SELECT COUNT(*) FROM Review WHERE restaurant_id = r.restaurant_id) AS review_count,
       (SELECT COUNT(*) FROM Favorites_Restaurant WHERE restaurant_id = r.restaurant_id) AS favorite_count
FROM Restaurant r
WHERE r.restaurant_id = @restaurant_id;

SELECT c.cuisine_name
FROM Serves s JOIN Cuisine c ON c.cuisine_id = s.cuisine_id
WHERE s.restaurant_id = @restaurant_id
ORDER BY c.cuisine_name;

SELECT day_of_week, open_time, close_time
FROM Restaurant_Hours WHERE restaurant_id = @restaurant_id ORDER BY day_of_week;

SELECT rv.review_id, u.username, rv.rating, rv.review_date, rv.title, rv.body
FROM Review rv JOIN `User` u ON u.user_id = rv.user_id
WHERE rv.restaurant_id = @restaurant_id
ORDER BY rv.review_date DESC, rv.review_id DESC;

SET @review_id = 1;
SELECT review_photo_url FROM Review_Photo WHERE review_id = @review_id;

SELECT p.photo_id, u.username, p.photo_url, p.caption, p.upload_date
FROM Restaurant_Photo p JOIN `User` u ON u.user_id = p.user_id
WHERE p.restaurant_id = @restaurant_id
ORDER BY p.upload_date DESC;

-- Popular dishes ranked by derived favorite_count.
SELECT m.meal_name, m.description, COUNT(fm.user_id) AS favorite_count
FROM Meal m
JOIN Favorites_Meal fm ON fm.restaurant_id = m.restaurant_id AND fm.meal_name = m.meal_name
WHERE m.restaurant_id = @restaurant_id
GROUP BY m.restaurant_id, m.meal_name
ORDER BY favorite_count DESC
LIMIT 5;

SELECT u.username, a.add_date
FROM adds_restaurant a JOIN `User` u ON u.user_id = a.user_id
WHERE a.restaurant_id = @restaurant_id;

-- User profile

SET @user_id = 1;

SELECT rv.review_id, r.name AS restaurant, rv.rating, rv.review_date, rv.title
FROM Review rv JOIN Restaurant r ON r.restaurant_id = rv.restaurant_id
WHERE rv.user_id = @user_id ORDER BY rv.review_date DESC;

SELECT r.restaurant_id, r.name, r.city, r.price_range
FROM Favorites_Restaurant f JOIN Restaurant r ON r.restaurant_id = f.restaurant_id
WHERE f.user_id = @user_id ORDER BY r.name;

SELECT r.name AS restaurant, fm.meal_name
FROM Favorites_Meal fm JOIN Restaurant r ON r.restaurant_id = fm.restaurant_id
WHERE fm.user_id = @user_id ORDER BY r.name, fm.meal_name;

-- Add data

-- Add a restaurant, attribute it to the user, give it a cuisine.
SET @name = 'Test Kitchen', @street = '100 Main St', @city = 'Charlottesville',
    @state = 'VA', @zip = '22902', @phone = '+1 434-555-0100',
    @lat = 38.0300, @lon = -78.4800, @price = 2;
INSERT INTO Restaurant (name, street, city, state, zip_code, phone,
                        latitude, longitude, price_range)
VALUES (@name, @street, @city, @state, @zip, @phone, @lat, @lon, @price);
SET @restaurant_id = LAST_INSERT_ID();

SET @user_id = 1;
INSERT INTO adds_restaurant (restaurant_id, user_id, add_date)
VALUES (@restaurant_id, @user_id, CURDATE());

SET @cuisine = 'american';
INSERT INTO Cuisine (cuisine_name) VALUES (@cuisine)
ON DUPLICATE KEY UPDATE cuisine_id = LAST_INSERT_ID(cuisine_id);
INSERT INTO Serves (restaurant_id, cuisine_id) VALUES (@restaurant_id, LAST_INSERT_ID());

SET @dow = 1, @open = '11:00:00', @close = '21:00:00';
INSERT INTO Restaurant_Hours (restaurant_id, day_of_week, open_time, close_time)
VALUES (@restaurant_id, @dow, @open, @close);

SET @user_id = 1, @rating = 5, @title = 'Excellent', @body = 'Fresh food and quick service.';
INSERT INTO Review (user_id, restaurant_id, rating, review_date, title, body)
VALUES (@user_id, @restaurant_id, @rating, CURDATE(), @title, @body);
SET @review_id = LAST_INSERT_ID();

SET @url = 'https://cdn.example.com/reviews/new_1.jpg';
INSERT INTO Review_Photo (review_id, review_photo_url) VALUES (@review_id, @url);

SET @url = 'https://cdn.example.com/restaurants/new.jpg', @caption = 'Patio';
INSERT INTO Restaurant_Photo (user_id, restaurant_id, photo_url, caption, upload_date)
VALUES (@user_id, @restaurant_id, @url, @caption, CURDATE());

INSERT IGNORE INTO Favorites_Restaurant (user_id, restaurant_id)
VALUES (@user_id, @restaurant_id);

-- Favoriting a dish; the Meal row is created by a trigger if it is new.
SET @meal_name = 'Margherita Pizza';
INSERT IGNORE INTO Meal (restaurant_id, meal_name) VALUES (@restaurant_id, @meal_name);
INSERT IGNORE INTO Favorites_Meal (user_id, restaurant_id, meal_name)
VALUES (@user_id, @restaurant_id, @meal_name);

-- Update data

SET @review_id = 1, @user_id = 1, @rating = 4,
    @title = 'Updated after a second visit', @body = 'Still good.';
UPDATE Review
SET rating = @rating, title = @title, body = @body, review_date = CURDATE()
WHERE review_id = @review_id AND user_id = @user_id;

SET @restaurant_id = 1, @phone = '+1 434-555-0199', @price = 3;
UPDATE Restaurant SET phone = @phone, price_range = @price
WHERE restaurant_id = @restaurant_id;

SET @restaurant_id = 1, @dow = 1, @open = '10:00:00', @close = '22:00:00';
UPDATE Restaurant_Hours SET open_time = @open, close_time = @close
WHERE restaurant_id = @restaurant_id AND day_of_week = @dow;

SET @photo_id = 1, @user_id = 1, @caption = 'Updated caption';
UPDATE Restaurant_Photo SET caption = @caption
WHERE photo_id = @photo_id AND user_id = @user_id;

-- Delete data

SET @review_id = 999999, @user_id = 1;
DELETE FROM Review WHERE review_id = @review_id AND user_id = @user_id;

SET @review_id = 999999, @url = 'https://cdn.example.com/reviews/x.jpg';
DELETE FROM Review_Photo WHERE review_id = @review_id AND review_photo_url = @url;

SET @photo_id = 999999, @user_id = 1;
DELETE FROM Restaurant_Photo WHERE photo_id = @photo_id AND user_id = @user_id;

SET @user_id = 1, @restaurant_id = 3;
DELETE FROM Favorites_Restaurant WHERE user_id = @user_id AND restaurant_id = @restaurant_id;

-- A trigger removes the Meal row if this was its last favorite.
SET @user_id = 1, @restaurant_id = 2, @meal_name = 'Margherita Pizza';
DELETE FROM Favorites_Meal
WHERE user_id = @user_id AND restaurant_id = @restaurant_id AND meal_name = @meal_name;

-- A trigger blocks this if it is the restaurant's last cuisine.
SET @restaurant_id = 4, @cuisine_id = 4;
DELETE FROM Serves WHERE restaurant_id = @restaurant_id AND cuisine_id = @cuisine_id;

SET @restaurant_id = 999999;
DELETE FROM Restaurant WHERE restaurant_id = @restaurant_id;
