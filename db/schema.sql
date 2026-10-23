-- Schema for Cville Eats (12 tables, BCNF). Derived values (avg_rating,
-- review_count, favorite_count, distance) are computed in queries, not stored.

CREATE TABLE `User` (
    user_id INT PRIMARY KEY AUTO_INCREMENT,
    username VARCHAR(25) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL
);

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
    CONSTRAINT chk_restaurant_latitude CHECK (latitude BETWEEN -90 AND 90),
    CONSTRAINT chk_restaurant_longitude CHECK (longitude BETWEEN -180 AND 180),
    -- price_range: 1 = $, 2 = $$, 3 = $$$, 4 = $$$$.
    CONSTRAINT chk_restaurant_price CHECK (price_range BETWEEN 1 AND 4)
);

CREATE TABLE Cuisine (
    cuisine_id INT PRIMARY KEY AUTO_INCREMENT,
    cuisine_name VARCHAR(100) NOT NULL UNIQUE
);

-- One submitting user per restaurant; imported restaurants have no row.
CREATE TABLE adds_restaurant (
    restaurant_id INT PRIMARY KEY,
    user_id INT NOT NULL,
    add_date DATE NOT NULL,
    CONSTRAINT fk_added_restaurant FOREIGN KEY (restaurant_id)
        REFERENCES Restaurant (restaurant_id) ON DELETE CASCADE,
    CONSTRAINT fk_added_user FOREIGN KEY (user_id)
        REFERENCES `User` (user_id) ON DELETE CASCADE
);

CREATE TABLE Restaurant_Hours (
    restaurant_id INT NOT NULL,
    day_of_week TINYINT NOT NULL,
    open_time TIME NOT NULL,
    close_time TIME NOT NULL,
    PRIMARY KEY (restaurant_id, day_of_week),
    CONSTRAINT fk_hours_restaurant FOREIGN KEY (restaurant_id)
        REFERENCES Restaurant (restaurant_id) ON DELETE CASCADE,
    -- day_of_week: Monday = 1 through Sunday = 7. Closed days have no row.
    CONSTRAINT chk_hours_day CHECK (day_of_week BETWEEN 1 AND 7),
    CONSTRAINT chk_hours_open CHECK (open_time >= '00:00:00' AND open_time < '24:00:00'),
    CONSTRAINT chk_hours_close CHECK (close_time >= '00:00:00' AND close_time < '24:00:00')
);

CREATE TABLE Serves (
    restaurant_id INT NOT NULL,
    cuisine_id INT NOT NULL,
    PRIMARY KEY (restaurant_id, cuisine_id),
    CONSTRAINT fk_serves_restaurant FOREIGN KEY (restaurant_id)
        REFERENCES Restaurant (restaurant_id) ON DELETE CASCADE,
    CONSTRAINT fk_serves_cuisine FOREIGN KEY (cuisine_id)
        REFERENCES Cuisine (cuisine_id) ON DELETE RESTRICT
);

CREATE TABLE Review (
    review_id INT PRIMARY KEY AUTO_INCREMENT,
    user_id INT NOT NULL,
    restaurant_id INT NOT NULL,
    rating TINYINT NOT NULL,
    review_date DATE NOT NULL,
    title VARCHAR(200),
    body TEXT,
    CONSTRAINT chk_review_rating CHECK (rating BETWEEN 1 AND 5),
    CONSTRAINT fk_review_user FOREIGN KEY (user_id)
        REFERENCES `User` (user_id) ON DELETE CASCADE,
    CONSTRAINT fk_review_restaurant FOREIGN KEY (restaurant_id)
        REFERENCES Restaurant (restaurant_id) ON DELETE CASCADE
);

CREATE TABLE Restaurant_Photo (
    photo_id INT PRIMARY KEY AUTO_INCREMENT,
    user_id INT NOT NULL,
    restaurant_id INT NOT NULL,
    photo_url VARCHAR(2048) NOT NULL,
    caption VARCHAR(500),
    upload_date DATE NOT NULL,
    CONSTRAINT fk_restaurant_photo_user FOREIGN KEY (user_id)
        REFERENCES `User` (user_id) ON DELETE CASCADE,
    CONSTRAINT fk_restaurant_photo_restaurant FOREIGN KEY (restaurant_id)
        REFERENCES Restaurant (restaurant_id) ON DELETE CASCADE
);

CREATE TABLE Meal (
    restaurant_id INT NOT NULL,
    meal_name VARCHAR(200) NOT NULL,
    description TEXT,
    PRIMARY KEY (restaurant_id, meal_name),
    CONSTRAINT fk_meal_restaurant FOREIGN KEY (restaurant_id)
        REFERENCES Restaurant (restaurant_id) ON DELETE CASCADE
);

CREATE TABLE Favorites_Restaurant (
    user_id INT NOT NULL,
    restaurant_id INT NOT NULL,
    PRIMARY KEY (user_id, restaurant_id),
    CONSTRAINT fk_favorite_restaurant_user FOREIGN KEY (user_id)
        REFERENCES `User` (user_id) ON DELETE CASCADE,
    CONSTRAINT fk_favorite_restaurant_restaurant FOREIGN KEY (restaurant_id)
        REFERENCES Restaurant (restaurant_id) ON DELETE CASCADE
);

CREATE TABLE Review_Photo (
    review_id INT NOT NULL,
    -- Bounded length (part of the PK); binary collation keeps URL case distinct.
    review_photo_url VARCHAR(512) CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL,
    PRIMARY KEY (review_id, review_photo_url),
    CONSTRAINT fk_review_photo_review FOREIGN KEY (review_id)
        REFERENCES Review (review_id) ON DELETE CASCADE
);

CREATE TABLE Favorites_Meal (
    user_id INT NOT NULL,
    restaurant_id INT NOT NULL,
    meal_name VARCHAR(200) NOT NULL,
    PRIMARY KEY (user_id, restaurant_id, meal_name),
    CONSTRAINT fk_favorite_meal_user FOREIGN KEY (user_id)
        REFERENCES `User` (user_id) ON DELETE CASCADE,
    CONSTRAINT fk_favorite_meal_meal FOREIGN KEY (restaurant_id, meal_name)
        REFERENCES Meal (restaurant_id, meal_name)
        ON DELETE CASCADE ON UPDATE CASCADE
);
