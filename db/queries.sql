-- ============================================================================
-- Application SQL: all non-advanced commands the app uses.
-- Charlottesville restaurant review app (CS 4750 Milestone 2).
--
-- Parameters shown as @vars so each statement is runnable and testable on its
-- own. In the application these are bound parameters (prepared statements), not
-- string-concatenated values.
--
-- Covers: Retrieve, Add (INSERT), Update, Delete. Table creation lives in
-- schema.sql; the advanced commands (trigger + stored procedures) live in
-- advanced.sql.
-- ============================================================================


-- ============================================================================
-- SECTION 1: AUTHENTICATION / USERS
-- ============================================================================

-- 1.1 Register a new user (password already hashed by the app).
SET @username = 'new_diner7', @password_hash = '$2b$12$examplehashexamplehashexamplehashexamplehashexampleX';
INSERT INTO `User` (username, password_hash)
VALUES (@username, @password_hash);

-- 1.2 Look up a user by username for login (app compares the hash itself).
SET @username = 'new_diner7';
SELECT user_id, username, password_hash
FROM `User`
WHERE username = @username;

-- 1.3 Check whether a username is already taken (registration validation).
SET @username = 'new_diner7';
SELECT EXISTS(SELECT 1 FROM `User` WHERE username = @username) AS taken;

-- 1.4 Change a user's password.
SET @user_id = 1, @password_hash = '$2b$12$newhashnewhashnewhashnewhashnewhashnewhashnewhashnewY';
UPDATE `User`
SET password_hash = @password_hash
WHERE user_id = @user_id;

-- 1.5 Delete a user account (cascades to their reviews, photos, favorites,
--     and add attributions via ON DELETE CASCADE).
SET @user_id = 999999;
DELETE FROM `User` WHERE user_id = @user_id;


-- ============================================================================
-- SECTION 2: RESTAURANT SEARCH & BROWSE (RETRIEVE)
-- ============================================================================

-- 2.1 Search restaurants by name or cuisine, with optional price filter,
--     showing derived avg_rating and review_count, sorted by rating.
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

-- 2.2 Nearby restaurants: derived distance (miles) from a reference point via
--     the haversine formula. 3958.8 = Earth radius in miles.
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

-- 2.3 Filter restaurants that serve a specific cuisine.
SET @cuisine = 'thai';
SELECT r.restaurant_id, r.name, r.city, r.price_range
FROM Restaurant r
JOIN Serves s  ON s.restaurant_id = r.restaurant_id
JOIN Cuisine c ON c.cuisine_id = s.cuisine_id
WHERE c.cuisine_name = @cuisine
ORDER BY r.name;

-- 2.4 Restaurants open right now (given a day-of-week 1-7 and a time).
--     Handles normal hours and ranges that close after midnight.
SET @dow = 5, @now = '19:30:00';
SELECT DISTINCT r.restaurant_id, r.name, h.open_time, h.close_time
FROM Restaurant r
JOIN Restaurant_Hours h ON h.restaurant_id = r.restaurant_id
WHERE h.day_of_week = @dow
  AND ( (h.open_time <= h.close_time AND @now BETWEEN h.open_time AND h.close_time)
     OR (h.open_time >  h.close_time AND (@now >= h.open_time OR @now <= h.close_time)) )
ORDER BY r.name;

-- 2.5 Top-rated restaurants overall (min 3 reviews to qualify).
SELECT r.restaurant_id, r.name,
       ROUND(AVG(rv.rating), 2) AS avg_rating,
       COUNT(*) AS review_count
FROM Restaurant r
JOIN Review rv ON rv.restaurant_id = r.restaurant_id
GROUP BY r.restaurant_id
HAVING review_count >= 3
ORDER BY avg_rating DESC, review_count DESC
LIMIT 10;


-- ============================================================================
-- SECTION 3: RESTAURANT DETAIL PAGE (RETRIEVE)
-- ============================================================================

-- 3.1 Core restaurant record plus derived avg_rating, review_count,
--     favorite_count.
SET @restaurant_id = 1;
SELECT r.*,
       ROUND((SELECT AVG(rating) FROM Review WHERE restaurant_id = r.restaurant_id), 2)
           AS avg_rating,
       (SELECT COUNT(*) FROM Review WHERE restaurant_id = r.restaurant_id)
           AS review_count,
       (SELECT COUNT(*) FROM Favorites_Restaurant WHERE restaurant_id = r.restaurant_id)
           AS favorite_count
FROM Restaurant r
WHERE r.restaurant_id = @restaurant_id;

-- 3.2 Cuisines served by a restaurant.
SET @restaurant_id = 1;
SELECT c.cuisine_name
FROM Serves s
JOIN Cuisine c ON c.cuisine_id = s.cuisine_id
WHERE s.restaurant_id = @restaurant_id
ORDER BY c.cuisine_name;

-- 3.3 Weekly hours for a restaurant (ordered Monday..Sunday).
SET @restaurant_id = 1;
SELECT day_of_week, open_time, close_time
FROM Restaurant_Hours
WHERE restaurant_id = @restaurant_id
ORDER BY day_of_week;

-- 3.4 Reviews for a restaurant, newest first, with author username.
SET @restaurant_id = 1;
SELECT rv.review_id, u.username, rv.rating, rv.review_date, rv.title, rv.body
FROM Review rv
JOIN `User` u ON u.user_id = rv.user_id
WHERE rv.restaurant_id = @restaurant_id
ORDER BY rv.review_date DESC, rv.review_id DESC;

-- 3.5 Photos attached to a single review.
SET @review_id = 1;
SELECT review_photo_url
FROM Review_Photo
WHERE review_id = @review_id;

-- 3.6 Restaurant photos uploaded by users.
SET @restaurant_id = 1;
SELECT p.photo_id, u.username, p.photo_url, p.caption, p.upload_date
FROM Restaurant_Photo p
JOIN `User` u ON u.user_id = p.user_id
WHERE p.restaurant_id = @restaurant_id
ORDER BY p.upload_date DESC;

-- 3.7 Popular dishes: top meals ranked by derived favorite_count.
--     Dishes with zero favorites never appear (INNER JOIN hides them).
SET @restaurant_id = 1, @top_n = 5;
SELECT m.meal_name, m.description,
       COUNT(fm.user_id) AS favorite_count
FROM Meal m
JOIN Favorites_Meal fm
     ON fm.restaurant_id = m.restaurant_id AND fm.meal_name = m.meal_name
WHERE m.restaurant_id = @restaurant_id
GROUP BY m.restaurant_id, m.meal_name
ORDER BY favorite_count DESC
LIMIT 5;

-- 3.8 Was this restaurant user-submitted, and by whom?
SET @restaurant_id = 1;
SELECT u.username, a.add_date
FROM adds_restaurant a
JOIN `User` u ON u.user_id = a.user_id
WHERE a.restaurant_id = @restaurant_id;


-- ============================================================================
-- SECTION 4: USER PROFILE (RETRIEVE)
-- ============================================================================

-- 4.1 A user's own reviews.
SET @user_id = 1;
SELECT rv.review_id, r.name AS restaurant, rv.rating, rv.review_date, rv.title
FROM Review rv
JOIN Restaurant r ON r.restaurant_id = rv.restaurant_id
WHERE rv.user_id = @user_id
ORDER BY rv.review_date DESC;

-- 4.2 A user's favorite restaurants.
SET @user_id = 1;
SELECT r.restaurant_id, r.name, r.city, r.price_range
FROM Favorites_Restaurant f
JOIN Restaurant r ON r.restaurant_id = f.restaurant_id
WHERE f.user_id = @user_id
ORDER BY r.name;

-- 4.3 A user's favorite meals (dish + its restaurant).
SET @user_id = 1;
SELECT r.name AS restaurant, fm.meal_name
FROM Favorites_Meal fm
JOIN Restaurant r ON r.restaurant_id = fm.restaurant_id
WHERE fm.user_id = @user_id
ORDER BY r.name, fm.meal_name;


-- ============================================================================
-- SECTION 5: ADD DATA (INSERT)
-- ============================================================================

-- 5.1 Add a restaurant via the Add Restaurant form, then attribute it to the
--     submitting user and give it at least one cuisine. (A stored procedure in
--     advanced.sql wraps this as a single transaction; these are the raw
--     statements.)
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

-- Attach a cuisine, creating the Cuisine row if needed.
SET @cuisine = 'american';
INSERT INTO Cuisine (cuisine_name)
VALUES (@cuisine)
ON DUPLICATE KEY UPDATE cuisine_id = LAST_INSERT_ID(cuisine_id);
INSERT INTO Serves (restaurant_id, cuisine_id)
VALUES (@restaurant_id, LAST_INSERT_ID());

-- 5.2 Add opening hours for one day.
SET @restaurant_id = 1, @dow = 1, @open = '11:00:00', @close = '21:00:00';
INSERT INTO Restaurant_Hours (restaurant_id, day_of_week, open_time, close_time)
VALUES (@restaurant_id, @dow, @open, @close);

-- 5.3 Post a review.
SET @user_id = 1, @restaurant_id = 2, @rating = 5,
    @title = 'Excellent', @body = 'Fresh food and quick service.';
INSERT INTO Review (user_id, restaurant_id, rating, review_date, title, body)
VALUES (@user_id, @restaurant_id, @rating, CURDATE(), @title, @body);
SET @review_id = LAST_INSERT_ID();

-- 5.4 Attach a photo to that review.
SET @url = 'https://cdn.example.com/reviews/new_1.jpg';
INSERT INTO Review_Photo (review_id, review_photo_url)
VALUES (@review_id, @url);

-- 5.5 Upload a restaurant photo.
SET @user_id = 1, @restaurant_id = 2,
    @url = 'https://cdn.example.com/restaurants/2_new.jpg', @caption = 'Patio';
INSERT INTO Restaurant_Photo (user_id, restaurant_id, photo_url, caption, upload_date)
VALUES (@user_id, @restaurant_id, @url, @caption, CURDATE());

-- 5.6 Favorite a restaurant (idempotent: ignore if already favorited).
SET @user_id = 1, @restaurant_id = 3;
INSERT IGNORE INTO Favorites_Restaurant (user_id, restaurant_id)
VALUES (@user_id, @restaurant_id);

-- 5.7 Favorite a dish. The Meal row is created the first time anyone favorites
--     it (a trigger in advanced.sql enforces this). App inserts the Meal, then
--     the favorite.
SET @restaurant_id = 2, @meal_name = 'Margherita Pizza';
INSERT IGNORE INTO Meal (restaurant_id, meal_name) VALUES (@restaurant_id, @meal_name);
SET @user_id = 1;
INSERT IGNORE INTO Favorites_Meal (user_id, restaurant_id, meal_name)
VALUES (@user_id, @restaurant_id, @meal_name);


-- ============================================================================
-- SECTION 6: UPDATE DATA
-- ============================================================================

-- 6.1 Edit a review (only the author may edit; app checks user_id, and the
--     WHERE clause enforces it defensively).
SET @review_id = 1, @user_id = 1, @rating = 4,
    @title = 'Updated after a second visit', @body = 'Still good.';
UPDATE Review
SET rating = @rating, title = @title, body = @body, review_date = CURDATE()
WHERE review_id = @review_id AND user_id = @user_id;

-- 6.2 Update restaurant details (e.g. corrected phone / price).
SET @restaurant_id = 1, @phone = '+1 434-555-0199', @price = 3;
UPDATE Restaurant
SET phone = @phone, price_range = @price
WHERE restaurant_id = @restaurant_id;

-- 6.3 Change hours for a given day.
SET @restaurant_id = 1, @dow = 1, @open = '10:00:00', @close = '22:00:00';
UPDATE Restaurant_Hours
SET open_time = @open, close_time = @close
WHERE restaurant_id = @restaurant_id AND day_of_week = @dow;

-- 6.4 Edit a photo caption.
SET @photo_id = 1, @user_id = 1, @caption = 'Updated caption';
UPDATE Restaurant_Photo
SET caption = @caption
WHERE photo_id = @photo_id AND user_id = @user_id;


-- ============================================================================
-- SECTION 7: DELETE DATA
-- ============================================================================

-- 7.1 Delete a review (author only). Cascades to its Review_Photo rows.
SET @review_id = 999999, @user_id = 1;
DELETE FROM Review WHERE review_id = @review_id AND user_id = @user_id;

-- 7.2 Remove a single photo from a review.
SET @review_id = 999999, @url = 'https://cdn.example.com/reviews/x.jpg';
DELETE FROM Review_Photo WHERE review_id = @review_id AND review_photo_url = @url;

-- 7.3 Delete a restaurant photo (owner only).
SET @photo_id = 999999, @user_id = 1;
DELETE FROM Restaurant_Photo WHERE photo_id = @photo_id AND user_id = @user_id;

-- 7.4 Unfavorite a restaurant (deletes only the link).
SET @user_id = 1, @restaurant_id = 3;
DELETE FROM Favorites_Restaurant
WHERE user_id = @user_id AND restaurant_id = @restaurant_id;

-- 7.5 Unfavorite a meal (deletes only the link; a trigger removes the Meal row
--     if it was the last favorite, per the design).
SET @user_id = 1, @restaurant_id = 2, @meal_name = 'Margherita Pizza';
DELETE FROM Favorites_Meal
WHERE user_id = @user_id AND restaurant_id = @restaurant_id
  AND meal_name = @meal_name;

-- 7.6 Remove a cuisine from a restaurant. A trigger (advanced.sql) blocks this
--     when it is the restaurant's last cuisine; here restaurant 4 serves two.
SET @restaurant_id = 4, @cuisine_id = 4;
DELETE FROM Serves
WHERE restaurant_id = @restaurant_id AND cuisine_id = @cuisine_id;

-- 7.7 Delete a restaurant entirely (cascades to hours, serves, reviews,
--     photos, meals, favorites, and add attribution).
SET @restaurant_id = 999999;
DELETE FROM Restaurant WHERE restaurant_id = @restaurant_id;
