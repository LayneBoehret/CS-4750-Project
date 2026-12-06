# CS 4750 — Milestone 2: Database Setup and SQL

**Project:** Cville Eats — a Charlottesville restaurant review and discovery app

**Team**

| Name | Computing ID |
|------|--------------|
| Anthony Gao | ffa9kw |
| Layne Boehret | jmj7kw |
| Isaac Lee | chn9bm |
| Peyton Via | prw3qz |

**Special helpers:** None.

> **How to finish this report:** This document contains every required section with
> the real output from our database. Export it to **PDF** (do **not** submit a Word
> doc). Where you see a **📷 Screenshot** callout, take the corresponding screenshot
> from the live Google Cloud SQL instance (phpMyAdmin or the `mysql` client) and paste
> it in. The formatted tables below are the exact expected output, so the screenshots
> should match them.

---

## Part 1 — Database Server

Our database is hosted on **Google Cloud SQL** running **MySQL 8.0**. The database is
named `cville_eats` and uses the `utf8mb4` character set so restaurant names and reviews
can contain any Unicode text.

**How we set it up**

1. Created a Cloud SQL (MySQL 8.0) instance in our GCP project.
2. Set the instance flag `log_bin_trust_function_creators = On` so triggers and stored
   procedures can be created without the `SUPER` privilege.
3. Created the database and loaded our SQL:
   ```sql
   CREATE DATABASE cville_eats CHARACTER SET utf8mb4;
   USE cville_eats;
   SOURCE milestone2_submission.sql;   -- schema + data + triggers + procedures + app queries
   ```
4. We back up the database regularly with the Cloud SQL **Export** feature, which
   produces the `.sql` file submitted alongside this report.

> **📷 Screenshot:** Cloud SQL instance overview page (instance ID, MySQL 8.0, region).

---

## Part 2 — Table Schemas, Row Counts, and Sample Data

Our design has **12 tables**, matching the normalized tables finalized in Milestone 1.
For each table we show the schema (`DESC`), the total number of rows
(`SELECT COUNT(*)`), and sample rows (`SELECT * ... LIMIT 5`).

Total data volume: **4,105 rows** across the 12 tables.

| Table | Rows | Source |
|-------|-----:|--------|
| User | 60 | synthetic |
| Restaurant | 191 | real (OSM Charlottesville) |
| Cuisine | 56 | real |
| Serves | 217 | real |
| adds_restaurant | 55 | synthetic |
| Restaurant_Hours | 1,022 | real |
| Review | 522 | synthetic |
| Review_Photo | 459 | synthetic |
| Restaurant_Photo | 172 | synthetic |
| Meal | 367 | synthetic |
| Favorites_Restaurant | 253 | synthetic |
| Favorites_Meal | 729 | synthetic |

### 2.1 User

```
DESC User;
+---------------+--------------+------+-----+---------+----------------+
| Field         | Type         | Null | Key | Default | Extra          |
+---------------+--------------+------+-----+---------+----------------+
| user_id       | int          | NO   | PRI | NULL    | auto_increment |
| username      | varchar(25)  | NO   | UNI | NULL    |                |
| password_hash | varchar(255) | NO   |     | NULL    |                |
+---------------+--------------+------+-----+---------+----------------+

SELECT COUNT(*) FROM User;   ->  60
```

Sample rows:

```
+---------+-----------------+--------------------------------------------------------------+
| user_id | username        | password_hash                                                |
+---------+-----------------+--------------------------------------------------------------+
|       1 | finley_nguyen29 | $2b$12$HQ609BCZSfM6/qwRjvn8ftOKxjd3k9iCiLflvBG5TXZZPpkblBHrr |
|       2 | riley_kim1      | $2b$12$d4K6Ar7sfld0Dfe5N36lIyL9Bw5srbcLgzH8GruclgOp2WhDWfJPh |
|       3 | olivia_adams90  | $2b$12$JGZ4A2Rvar8oLc8GjiF3mR6KTbnRDVelZb5PrAo9ulVaXLq1EHu7L |
|       4 | ethan_davis56   | $2b$12$nko1DQEvQBnoFUiyuvoyMNVVnIjxqVZZbu6mQ.2yZ7ZBSLJLbRNyj |
|       5 | riley_king4     | $2b$12$wZxwS4RgrwI/1W7G9vXXByILIxg5ANmkQpx1Q6rWs2QVIBvSHtPmE |
+---------+-----------------+--------------------------------------------------------------+
```

Passwords are stored only as bcrypt hashes; no plaintext credential is ever kept.

> **📷 Screenshot:** `DESC User;`, `SELECT COUNT(*) FROM User;`, `SELECT * FROM User LIMIT 5;`

### 2.2 Restaurant

```
DESC Restaurant;
+---------------+---------------+------+-----+---------+----------------+
| Field         | Type          | Null | Key | Default | Extra          |
+---------------+---------------+------+-----+---------+----------------+
| restaurant_id | int           | NO   | PRI | NULL    | auto_increment |
| name          | varchar(200)  | NO   | MUL | NULL    |                |
| street        | varchar(255)  | NO   |     | NULL    |                |
| city          | varchar(100)  | NO   |     | NULL    |                |
| state         | varchar(100)  | NO   |     | NULL    |                |
| zip_code      | varchar(20)   | NO   |     | NULL    |                |
| phone         | varchar(30)   | YES  |     | NULL    |                |
| latitude      | decimal(9,6)  | NO   |     | NULL    |                |
| longitude     | decimal(10,6) | NO   |     | NULL    |                |
| price_range   | tinyint       | NO   |     | NULL    |                |
+---------------+---------------+------+-----+---------+----------------+

SELECT COUNT(*) FROM Restaurant;   ->  191
```

Sample rows:

```
+---------------+------------------------------+---------------------------+-----------------+-------+----------+-----------------+-----------+------------+-------------+
| restaurant_id | name                         | street                    | city            | state | zip_code | phone           | latitude  | longitude  | price_range |
+---------------+------------------------------+---------------------------+-----------------+-------+----------+-----------------+-----------+------------+-------------+
|             1 | Brown's                      | 1210 Avon Street          | Charlottesville | VA    | 22903    | NULL            | 38.020067 | -78.481932 |           2 |
|             2 | Black Cow Chophouse          | 420 West Main Street      | Charlottesville | VA    | 22903    | +1-434-270-0333 | 38.030651 | -78.487542 |           4 |
|             3 | Tavern & Grocery             | 333 West Main Street      | Charlottesville | VA    | 22903    | +1-434-293-7403 | 38.030762 | -78.486366 |           2 |
|             4 | Hibachi Grill Supreme Buffet | 1185 Seminole Trail       | Charlottesville | VA    | 22901    | +1-434-973-8889 | 38.068332 | -78.485188 |           3 |
|             5 | Guadalajara                  | 108 Town and Country Lane | Charlottesville | VA    | 22911    | +1 434-293-3538 | 38.033868 | -78.449438 |           2 |
+---------------+------------------------------+---------------------------+-----------------+-------+----------+-----------------+-----------+------------+-------------+
```

> **📷 Screenshot:** `DESC Restaurant;`, `SELECT COUNT(*) FROM Restaurant;`, `SELECT * FROM Restaurant LIMIT 5;`

### 2.3 Cuisine

```
DESC Cuisine;
+--------------+--------------+------+-----+---------+----------------+
| Field        | Type         | Null | Key | Default | Extra          |
+--------------+--------------+------+-----+---------+----------------+
| cuisine_id   | int          | NO   | PRI | NULL    | auto_increment |
| cuisine_name | varchar(100) | NO   | UNI | NULL    |                |
+--------------+--------------+------+-----+---------+----------------+

SELECT COUNT(*) FROM Cuisine;   ->  56
```

Sample rows:

```
+------------+--------------+
| cuisine_id | cuisine_name |
+------------+--------------+
|         13 | afghan       |
|          1 | american     |
|         17 | asian        |
|         26 | bagel        |
|         12 | barbecue     |
+------------+--------------+
```

> **📷 Screenshot:** `DESC Cuisine;`, `SELECT COUNT(*) FROM Cuisine;`, `SELECT * FROM Cuisine LIMIT 5;`

### 2.4 Serves

```
DESC Serves;
+---------------+------+------+-----+---------+-------+
| Field         | Type | Null | Key | Default | Extra |
+---------------+------+------+-----+---------+-------+
| restaurant_id | int  | NO   | PRI | NULL    |       |
| cuisine_id    | int  | NO   | PRI | NULL    |       |
+---------------+------+------+-----+---------+-------+

SELECT COUNT(*) FROM Serves;   ->  217
```

Sample rows:

```
+---------------+------------+
| restaurant_id | cuisine_id |
+---------------+------------+
|             1 |          1 |
|             3 |          1 |
|             6 |          1 |
|            12 |          1 |
|            16 |          1 |
+---------------+------------+
```

> **📷 Screenshot:** `DESC Serves;`, `SELECT COUNT(*) FROM Serves;`, `SELECT * FROM Serves LIMIT 5;`

### 2.5 adds_restaurant

```
DESC adds_restaurant;
+---------------+------+------+-----+---------+-------+
| Field         | Type | Null | Key | Default | Extra |
+---------------+------+------+-----+---------+-------+
| restaurant_id | int  | NO   | PRI | NULL    |       |
| user_id       | int  | NO   | MUL | NULL    |       |
| add_date      | date | NO   |     | NULL    |       |
+---------------+------+------+-----+---------+-------+

SELECT COUNT(*) FROM adds_restaurant;   ->  55
```

Sample rows:

```
+---------------+---------+------------+
| restaurant_id | user_id | add_date   |
+---------------+---------+------------+
|             3 |      56 | 2025-09-25 |
|             7 |      11 | 2026-05-14 |
|            11 |      46 | 2026-09-13 |
|            12 |      21 | 2025-04-01 |
|            13 |      14 | 2026-01-25 |
+---------------+---------+------------+
```

Only 55 of 191 restaurants have an `adds_restaurant` row: the rest were imported from a
public source and have no submitting user (partial participation, per the design).

> **📷 Screenshot:** `DESC adds_restaurant;`, `SELECT COUNT(*) ...;`, `SELECT * ... LIMIT 5;`

### 2.6 Restaurant_Hours

```
DESC Restaurant_Hours;
+---------------+---------+------+-----+---------+-------+
| Field         | Type    | Null | Key | Default | Extra |
+---------------+---------+------+-----+---------+-------+
| restaurant_id | int     | NO   | PRI | NULL    |       |
| day_of_week   | tinyint | NO   | PRI | NULL    |       |
| open_time     | time    | NO   |     | NULL    |       |
| close_time    | time    | NO   |     | NULL    |       |
+---------------+---------+------+-----+---------+-------+

SELECT COUNT(*) FROM Restaurant_Hours;   ->  1022
```

Sample rows (`day_of_week`: 1 = Monday … 7 = Sunday):

```
+---------------+-------------+-----------+------------+
| restaurant_id | day_of_week | open_time | close_time |
+---------------+-------------+-----------+------------+
|             2 |           3 | 16:30:00  | 21:15:00   |
|             2 |           4 | 16:30:00  | 21:15:00   |
|             2 |           5 | 16:30:00  | 21:15:00   |
|             2 |           6 | 16:30:00  | 21:15:00   |
|             2 |           7 | 16:30:00  | 21:15:00   |
+---------------+-------------+-----------+------------+
```

A closed day has no row. Per the design we store one shift per day (no split shifts).

> **📷 Screenshot:** `DESC Restaurant_Hours;`, `SELECT COUNT(*) ...;`, `SELECT * ... LIMIT 5;`

### 2.7 Review

```
DESC Review;
+---------------+--------------+------+-----+---------+----------------+
| Field         | Type         | Null | Key | Default | Extra          |
+---------------+--------------+------+-----+---------+----------------+
| review_id     | int          | NO   | PRI | NULL    | auto_increment |
| user_id       | int          | NO   | MUL | NULL    |                |
| restaurant_id | int          | NO   | MUL | NULL    |                |
| rating        | tinyint      | NO   |     | NULL    |                |
| review_date   | date         | NO   |     | NULL    |                |
| title         | varchar(200) | YES  |     | NULL    |                |
| body          | text         | YES  |     | NULL    |                |
+---------------+--------------+------+-----+---------+----------------+

SELECT COUNT(*) FROM Review;   ->  522
```

Sample rows:

```
+-----------+---------+---------------+--------+-------------+--------------------+---------------------------------------------------------------------------+
| review_id | user_id | restaurant_id | rating | review_date | title              | body                                                                      |
+-----------+---------+---------------+--------+-------------+--------------------+---------------------------------------------------------------------------+
|         1 |       6 |             1 |      5 | 2026-01-27  | Will come back     | Flavors were a little bland for my taste, but the service made up for it. |
|         2 |      16 |             1 |      3 | 2025-09-02  | Not worth the wait | Decent food but the wait was longer than expected.                        |
|         3 |      51 |             1 |      5 | 2025-11-02  | Solid meal         | Would have given five stars if the order came out correct.                |
|         4 |      23 |             2 |      5 | 2026-09-12  | Fantastic service  | Prices are fair for the quality. Parking can be tricky.                   |
|         5 |      11 |             2 |      5 | 2026-07-25  | A bit overrated    | The place was packed, so clearly locals love it.                          |
+-----------+---------+---------------+--------+-------------+--------------------+---------------------------------------------------------------------------+
```

`title` and `body` are optional; a user may post multiple reviews for one restaurant.

> **📷 Screenshot:** `DESC Review;`, `SELECT COUNT(*) FROM Review;`, `SELECT * FROM Review LIMIT 5;`

### 2.8 Review_Photo

```
DESC Review_Photo;
+------------------+--------------+------+-----+---------+-------+
| Field            | Type         | Null | Key | Default | Extra |
+------------------+--------------+------+-----+---------+-------+
| review_id        | int          | NO   | PRI | NULL    |       |
| review_photo_url | varchar(512) | NO   | PRI | NULL    |       |
+------------------+--------------+------+-----+---------+-------+

SELECT COUNT(*) FROM Review_Photo;   ->  459
```

Sample rows:

```
+-----------+-----------------------------------------+
| review_id | review_photo_url                        |
+-----------+-----------------------------------------+
|         2 | https://cdn.example.com/reviews/2_0.jpg |
|         4 | https://cdn.example.com/reviews/4_0.jpg |
|         6 | https://cdn.example.com/reviews/6_0.jpg |
|         7 | https://cdn.example.com/reviews/7_0.jpg |
|         9 | https://cdn.example.com/reviews/9_0.jpg |
+-----------+-----------------------------------------+
```

> **📷 Screenshot:** `DESC Review_Photo;`, `SELECT COUNT(*) ...;`, `SELECT * ... LIMIT 5;`

### 2.9 Restaurant_Photo

```
DESC Restaurant_Photo;
+---------------+---------------+------+-----+---------+----------------+
| Field         | Type          | Null | Key | Default | Extra          |
+---------------+---------------+------+-----+---------+----------------+
| photo_id      | int           | NO   | PRI | NULL    | auto_increment |
| user_id       | int           | NO   | MUL | NULL    |                |
| restaurant_id | int           | NO   | MUL | NULL    |                |
| photo_url     | varchar(2048) | NO   |     | NULL    |                |
| caption       | varchar(500)  | YES  |     | NULL    |                |
| upload_date   | date          | NO   |     | NULL    |                |
+---------------+---------------+------+-----+---------+----------------+

SELECT COUNT(*) FROM Restaurant_Photo;   ->  172
```

Sample rows:

```
+----------+---------+---------------+---------------------------------------------+------------+-------------+
| photo_id | user_id | restaurant_id | photo_url                                   | caption    | upload_date |
+----------+---------+---------------+---------------------------------------------+------------+-------------+
|        1 |      19 |             1 | https://cdn.example.com/restaurants/1_1.jpg | NULL       | 2025-12-11  |
|        2 |      15 |             1 | https://cdn.example.com/restaurants/1_2.jpg | NULL       | 2025-09-09  |
|        3 |      44 |             3 | https://cdn.example.com/restaurants/3_3.jpg | The patio  | 2026-01-25  |
|        4 |      19 |             4 | https://cdn.example.com/restaurants/4_4.jpg | Great view | 2026-06-03  |
|        5 |       1 |             4 | https://cdn.example.com/restaurants/4_5.jpg | Dessert!   | 2025-06-23  |
+----------+---------+---------------+---------------------------------------------+------------+-------------+
```

`caption` is optional (some rows are NULL).

> **📷 Screenshot:** `DESC Restaurant_Photo;`, `SELECT COUNT(*) ...;`, `SELECT * ... LIMIT 5;`

### 2.10 Meal

```
DESC Meal;
+---------------+--------------+------+-----+---------+-------+
| Field         | Type         | Null | Key | Default | Extra |
+---------------+--------------+------+-----+---------+-------+
| restaurant_id | int          | NO   | PRI | NULL    |       |
| meal_name     | varchar(200) | NO   | PRI | NULL    |       |
| description   | text         | YES  |     | NULL    |       |
+---------------+--------------+------+-----+---------+-------+

SELECT COUNT(*) FROM Meal;   ->  367
```

Sample rows:

```
+---------------+----------------+-------------+
| restaurant_id | meal_name      | description |
+---------------+----------------+-------------+
|             1 | Cobb Salad     | NULL        |
|             1 | House Special  | NULL        |
|             2 | Chef's Platter | NULL        |
|             2 | Side Salad     | NULL        |
|             3 | BLT Sandwich   | NULL        |
+---------------+----------------+-------------+
```

`Meal` is a weak entity identified by `(restaurant_id, meal_name)`. A meal row exists
because at least one user favorited that dish; `description` is optional.

> **📷 Screenshot:** `DESC Meal;`, `SELECT COUNT(*) FROM Meal;`, `SELECT * FROM Meal LIMIT 5;`

### 2.11 Favorites_Restaurant

```
DESC Favorites_Restaurant;
+---------------+------+------+-----+---------+-------+
| Field         | Type | Null | Key | Default | Extra |
+---------------+------+------+-----+---------+-------+
| user_id       | int  | NO   | PRI | NULL    |       |
| restaurant_id | int  | NO   | PRI | NULL    |       |
+---------------+------+------+-----+---------+-------+

SELECT COUNT(*) FROM Favorites_Restaurant;   ->  253
```

Sample rows:

```
+---------+---------------+
| user_id | restaurant_id |
+---------+---------------+
|      44 |             1 |
|      24 |             2 |
|      44 |             3 |
|      19 |             7 |
|       7 |             9 |
+---------+---------------+
```

> **📷 Screenshot:** `DESC Favorites_Restaurant;`, `SELECT COUNT(*) ...;`, `SELECT * ... LIMIT 5;`

### 2.12 Favorites_Meal

```
DESC Favorites_Meal;
+---------------+--------------+------+-----+---------+-------+
| Field         | Type         | Null | Key | Default | Extra |
+---------------+--------------+------+-----+---------+-------+
| user_id       | int          | NO   | PRI | NULL    |       |
| restaurant_id | int          | NO   | PRI | NULL    |       |
| meal_name     | varchar(200) | NO   | PRI | NULL    |       |
+---------------+--------------+------+-----+---------+-------+

SELECT COUNT(*) FROM Favorites_Meal;   ->  729
```

Sample rows:

```
+---------+---------------+----------------+
| user_id | restaurant_id | meal_name      |
+---------+---------------+----------------+
|      54 |             1 | Cobb Salad     |
|      58 |             1 | Cobb Salad     |
|      49 |             1 | House Special  |
|      12 |             2 | Chef's Platter |
|      23 |             2 | Chef's Platter |
+---------+---------------+----------------+
```

> **📷 Screenshot:** `DESC Favorites_Meal;`, `SELECT COUNT(*) ...;`, `SELECT * ... LIMIT 5;`

### 2.13 Data is practical and sufficient — justification

- **Restaurants, cuisines, hours, and locations are real.** The 191 restaurants, their
  addresses, latitude/longitude, 56 cuisines, 217 cuisine assignments, and 1,022 hour
  rows were extracted from the public OpenStreetMap export of Charlottesville
  (`data/raw/export.geojson`), cleaned by `scripts/dataCleaner.py`. This is a realistic,
  complete snapshot of the city's dining scene — exactly the domain our app serves.
- **User-generated content is synthetic but realistic and reproducible.** There is no
  public dataset of reviews/favorites for these restaurants, so we generated 60 users,
  522 reviews, 459 review photos, 172 restaurant photos, 367 meals, and 982 favorites
  with `scripts/generate_seed.py` (fixed random seed `4750`, so the data regenerates
  identically). Ratings are weighted toward 3–5 stars like real review sites; reviews,
  photos, and favorites are distributed unevenly across restaurants, so popularity
  rankings and average ratings are meaningful.
- **Volumes fit the domain.** High-cardinality tables that drive the app (reviews,
  favorites, hours) have hundreds to a thousand rows; naturally small lookup tables
  (cuisines) have a few dozen. This mirrors the guidance in the assignment: the number
  of rows reflects the nature of each table.

---

## Part 3 — Final ER Diagram and Schema Statements

The design is unchanged from Milestone 1; all 12 tables are implemented.

> **📷 Insert the final ER diagram here** (from our Milestone 1 "Database design"
> document — the restaurant/review/meal/favorites diagram).

**Normalized relations (BCNF).** Primary-key attributes are <u>underlined</u>.

```
User(user_id, username, password_hash)
    UNIQUE username; NOT NULL username, password_hash

Restaurant(restaurant_id, name, street, city, state, zip_code, phone,
           latitude, longitude, price_range)
    UNIQUE (name, street, zip_code)
    NOT NULL name, street, city, state, zip_code, latitude, longitude, price_range

Cuisine(cuisine_id, cuisine_name)
    UNIQUE cuisine_name; NOT NULL cuisine_name

Serves(restaurant_id, cuisine_id)
    FK restaurant_id -> Restaurant, cuisine_id -> Cuisine

adds_restaurant(restaurant_id, user_id, add_date)
    FK restaurant_id -> Restaurant, user_id -> User

Restaurant_Hours(restaurant_id, day_of_week, open_time, close_time)
    FK restaurant_id -> Restaurant

Review(review_id, user_id, restaurant_id, rating, review_date, title, body)
    FK user_id -> User, restaurant_id -> Restaurant
    NOT NULL user_id, restaurant_id, rating, review_date

Review_Photo(review_id, review_photo_url)
    FK review_id -> Review

Restaurant_Photo(photo_id, user_id, restaurant_id, photo_url, caption, upload_date)
    FK user_id -> User, restaurant_id -> Restaurant
    NOT NULL user_id, restaurant_id, photo_url, upload_date

Meal(restaurant_id, meal_name, description)        -- weak entity
    FK restaurant_id -> Restaurant

Favorites_Restaurant(user_id, restaurant_id)
    FK user_id -> User, restaurant_id -> Restaurant

Favorites_Meal(user_id, restaurant_id, meal_name)
    FK user_id -> User, (restaurant_id, meal_name) -> Meal
```

Every table satisfies BCNF (each determinant is a candidate key); the Milestone 1
functional-dependency analysis still holds.

---

## Part 4 — SQL Commands

The complete, runnable SQL is in the submitted `.sql` file. This section lists
representative commands by category. (In the app, the `@variable` placeholders are
bound parameters of prepared statements, never string-concatenated.)

### 4.1 Create tables (DDL)

All 12 tables are created in `schema.sql`. Example:

```sql
CREATE TABLE Restaurant (
    restaurant_id INT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(200) NOT NULL,
    street VARCHAR(255) NOT NULL,
    city VARCHAR(100) NOT NULL,
    state VARCHAR(100) NOT NULL,
    zip_code VARCHAR(20) NOT NULL,
    phone VARCHAR(30),
    latitude DECIMAL(9,6) NOT NULL,
    longitude DECIMAL(10,6) NOT NULL,
    price_range TINYINT NOT NULL,
    CONSTRAINT uq_restaurant_address UNIQUE (name, street, zip_code),
    CONSTRAINT chk_restaurant_latitude  CHECK (latitude  BETWEEN -90 AND 90),
    CONSTRAINT chk_restaurant_longitude CHECK (longitude BETWEEN -180 AND 180),
    CONSTRAINT chk_restaurant_price     CHECK (price_range BETWEEN 1 AND 4)
);
```

### 4.2 Retrieve data (SELECT)

**Search by name or cuisine with derived rating and review count:**

```sql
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
```

**Nearby restaurants — derived distance via the haversine formula:**

```sql
SELECT r.restaurant_id, r.name,
       ROUND(3958.8 * ACOS(
           COS(RADIANS(@ref_lat)) * COS(RADIANS(r.latitude)) *
           COS(RADIANS(r.longitude) - RADIANS(@ref_lon)) +
           SIN(RADIANS(@ref_lat)) * SIN(RADIANS(r.latitude))
       ), 2) AS distance_miles
FROM Restaurant r
HAVING distance_miles <= @radius_miles
ORDER BY distance_miles ASC;
```

**Restaurant detail — derived avg_rating, review_count, favorite_count:**

```sql
SELECT r.*,
       (SELECT ROUND(AVG(rating),2) FROM Review WHERE restaurant_id = r.restaurant_id) AS avg_rating,
       (SELECT COUNT(*) FROM Review  WHERE restaurant_id = r.restaurant_id) AS review_count,
       (SELECT COUNT(*) FROM Favorites_Restaurant WHERE restaurant_id = r.restaurant_id) AS favorite_count
FROM Restaurant r
WHERE r.restaurant_id = @restaurant_id;
```

**Popular dishes — top meals ranked by derived favorite_count:**

```sql
SELECT m.meal_name, COUNT(fm.user_id) AS favorite_count
FROM Meal m
JOIN Favorites_Meal fm
     ON fm.restaurant_id = m.restaurant_id AND fm.meal_name = m.meal_name
WHERE m.restaurant_id = @restaurant_id
GROUP BY m.restaurant_id, m.meal_name
ORDER BY favorite_count DESC
LIMIT 5;
```

**Open now** (day + time), a user's reviews, a user's favorites, weekly hours, and other
retrieve queries are in Sections 2–4 of the `.sql` file.

### 4.3 Add data (INSERT)

```sql
-- Register a user
INSERT INTO `User` (username, password_hash) VALUES (@username, @password_hash);

-- Post a review
INSERT INTO Review (user_id, restaurant_id, rating, review_date, title, body)
VALUES (@user_id, @restaurant_id, @rating, CURDATE(), @title, @body);

-- Favorite a restaurant (idempotent)
INSERT IGNORE INTO Favorites_Restaurant (user_id, restaurant_id)
VALUES (@user_id, @restaurant_id);

-- Attach a cuisine, creating the Cuisine row if new
INSERT INTO Cuisine (cuisine_name) VALUES (@cuisine)
ON DUPLICATE KEY UPDATE cuisine_id = LAST_INSERT_ID(cuisine_id);
INSERT INTO Serves (restaurant_id, cuisine_id) VALUES (@restaurant_id, LAST_INSERT_ID());
```

### 4.4 Update data (UPDATE)

```sql
-- Edit a review (author only)
UPDATE Review
SET rating = @rating, title = @title, body = @body, review_date = CURDATE()
WHERE review_id = @review_id AND user_id = @user_id;

-- Correct restaurant details
UPDATE Restaurant SET phone = @phone, price_range = @price
WHERE restaurant_id = @restaurant_id;

-- Change hours for one day
UPDATE Restaurant_Hours SET open_time = @open, close_time = @close
WHERE restaurant_id = @restaurant_id AND day_of_week = @dow;
```

### 4.5 Delete data (DELETE)

```sql
-- Delete a review (author only); cascades to Review_Photo
DELETE FROM Review WHERE review_id = @review_id AND user_id = @user_id;

-- Unfavorite a restaurant (deletes only the link)
DELETE FROM Favorites_Restaurant WHERE user_id = @user_id AND restaurant_id = @restaurant_id;

-- Delete a user; cascades to their reviews, photos, favorites, attributions
DELETE FROM `User` WHERE user_id = @user_id;
```

### 4.6 Advanced SQL commands

We implement **three** of the four advanced types (two are required):

#### (a) CHECK constraints — `schema.sql`

Enforce value-level business rules directly in the tables:

```sql
-- Review
CONSTRAINT chk_review_rating CHECK (rating BETWEEN 1 AND 5)
-- Restaurant
CONSTRAINT chk_restaurant_price     CHECK (price_range BETWEEN 1 AND 4),
CONSTRAINT chk_restaurant_latitude  CHECK (latitude  BETWEEN -90 AND 90),
CONSTRAINT chk_restaurant_longitude CHECK (longitude BETWEEN -180 AND 180)
-- Restaurant_Hours
CONSTRAINT chk_hours_day   CHECK (day_of_week BETWEEN 1 AND 7),
CONSTRAINT chk_hours_open  CHECK (open_time  >= '00:00:00' AND open_time  < '24:00:00'),
CONSTRAINT chk_hours_close CHECK (close_time >= '00:00:00' AND close_time < '24:00:00')
```

**Verified:** `INSERT INTO Review (...) VALUES (..., 7, ...)` is rejected with
`Check constraint 'chk_review_rating' is violated`.

#### (b) Triggers — `advanced.sql`

Three triggers enforce cross-row rules the design requires:

1. **`trg_favmeal_before_insert`** — a `Meal` is created the first time a dish is
   favorited. Before inserting into `Favorites_Meal`, create the `Meal` row if it does
   not exist.
2. **`trg_favmeal_after_delete`** — a dish with no remaining favorites disappears. After
   deleting a `Favorites_Meal` row, delete the `Meal` row if no favorites remain.
3. **`trg_serves_before_delete`** — every restaurant must keep at least one cuisine
   (`Serves` total participation). Block deleting a restaurant's last cuisine with
   `SIGNAL SQLSTATE '45000'`.

```sql
CREATE TRIGGER trg_favmeal_before_insert
BEFORE INSERT ON Favorites_Meal
FOR EACH ROW
BEGIN
    IF NOT EXISTS (SELECT 1 FROM Meal
                   WHERE restaurant_id = NEW.restaurant_id
                     AND meal_name = NEW.meal_name) THEN
        INSERT INTO Meal (restaurant_id, meal_name)
        VALUES (NEW.restaurant_id, NEW.meal_name);
    END IF;
END;

CREATE TRIGGER trg_favmeal_after_delete
AFTER DELETE ON Favorites_Meal
FOR EACH ROW
BEGIN
    IF NOT EXISTS (SELECT 1 FROM Favorites_Meal
                   WHERE restaurant_id = OLD.restaurant_id
                     AND meal_name = OLD.meal_name) THEN
        DELETE FROM Meal
        WHERE restaurant_id = OLD.restaurant_id
          AND meal_name = OLD.meal_name;
    END IF;
END;

CREATE TRIGGER trg_serves_before_delete
BEFORE DELETE ON Serves
FOR EACH ROW
BEGIN
    IF (SELECT COUNT(*) FROM Serves WHERE restaurant_id = OLD.restaurant_id) <= 1
       AND EXISTS (SELECT 1 FROM Restaurant WHERE restaurant_id = OLD.restaurant_id) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'A restaurant must serve at least one cuisine.';
    END IF;
END;
```

**Verified:**
- Favoriting a new dish inserts the `Meal` row (count 0 → 1); removing the last favorite
  deletes it (1 → 0).
- Deleting a restaurant's only cuisine fails with
  `ERROR 1644 (45000): A restaurant must serve at least one cuisine.`
- Deleting a whole restaurant still works, because MySQL does not fire triggers on
  foreign-key cascade deletes.

#### (c) Stored procedures — `advanced.sql`

```sql
-- Atomically add a restaurant WITH at least one cuisine (enforces total
-- participation), optionally recording the submitting user. Returns the new id.
CALL add_restaurant_with_cuisine('Blue Door Cafe','55 Elm St','Charlottesville',
     'VA','22901','+1 434-555-0170',38.03,-78.48,2,'american',1,@new_id);

-- Post a review with existence validation; stamps today's date.
CALL add_review(1, 2, 5, 'Great', 'Loved it', @rid);

-- Return a restaurant's derived stats (avg_rating, review_count, favorite_count).
CALL get_restaurant_summary(1);
```

`add_restaurant_with_cuisine` wraps the insert in a transaction with an
`EXIT HANDLER FOR SQLEXCEPTION` that rolls back on any error, so a restaurant is never
created without a cuisine. `add_review` raises `SIGNAL SQLSTATE '45000'` ("Unknown
restaurant." / "Unknown user.") when given bad ids.

**Verified:** `add_restaurant_with_cuisine(...)` created restaurant 192 with its
`Serves` and `adds_restaurant` rows in one call; `get_restaurant_summary(1)` returned
`avg_rating 4.33, review_count 3, favorite_count 1`; `add_review(1, 999999, ...)`
correctly failed with "Unknown restaurant."

---

## Testing and Verification

All SQL was loaded and exercised end-to-end on MySQL before submission:

1. `schema.sql`, `seed.sql`, and `advanced.sql` load with **no errors**; all 12 tables
   populate (4,105 rows total).
2. Every statement in the application-query file executes successfully.
3. CHECK constraints, all three triggers, and all three stored procedures were run and
   produced the expected results and errors (see "Verified" notes above).

---

## Submission Checklist

- [x] `.sql` file with all commands (`milestone2_submission.sql`).
- [ ] This report exported to **PDF** with GCP screenshots pasted into the 📷 slots.
- [ ] Final ER diagram image inserted in Part 3.
- [ ] Peer evaluation submitted individually by each member (not part of this report).
- [ ] Partners connected on the Gradescope submission.
