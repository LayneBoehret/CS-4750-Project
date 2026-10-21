
CREATE TABLE `User` (
    user_id INT PRIMARY KEY AUTO_INCREMENT,
    username VARCHAR(25) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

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
    -- Proposed convention: 1 = $, 2 = $$, 3 = $$$, 4 = $$$$.
    CONSTRAINT chk_restaurant_price CHECK (price_range BETWEEN 1 AND 4)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE Cuisine (
    cuisine_id INT PRIMARY KEY AUTO_INCREMENT,
    cuisine_name VARCHAR(100) NOT NULL UNIQUE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- At most one submitting user per restaurant.
-- Imported restaurants have no row in this table.
CREATE TABLE adds_restaurant (
    restaurant_id INT PRIMARY KEY,
    user_id INT NOT NULL,
    add_date DATE NOT NULL,
    CONSTRAINT fk_added_restaurant FOREIGN KEY (restaurant_id)
        REFERENCES Restaurant (restaurant_id) ON DELETE CASCADE,
    CONSTRAINT fk_added_user FOREIGN KEY (user_id)
        REFERENCES `User` (user_id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE Restaurant_Hours (
    restaurant_id INT NOT NULL,
    day_of_week TINYINT NOT NULL,
    open_time TIME NOT NULL,
    close_time TIME NOT NULL,
    PRIMARY KEY (restaurant_id, day_of_week),
    CONSTRAINT fk_hours_restaurant FOREIGN KEY (restaurant_id)
        REFERENCES Restaurant (restaurant_id) ON DELETE CASCADE,
    -- Proposed convention: Monday = 1 through Sunday = 7.
    CONSTRAINT chk_hours_day CHECK (day_of_week BETWEEN 1 AND 7),
    CONSTRAINT chk_hours_open CHECK (open_time >= '00:00:00' AND open_time < '24:00:00'),
    CONSTRAINT chk_hours_close CHECK (close_time >= '00:00:00' AND close_time < '24:00:00')
    -- Closed days have no row. An earlier close time means next-day closing.
    -- Team must decide how to represent 24-hour opening versus equal times.
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE Serves (
    restaurant_id INT NOT NULL,
    cuisine_id INT NOT NULL,
    PRIMARY KEY (restaurant_id, cuisine_id),
    CONSTRAINT fk_serves_restaurant FOREIGN KEY (restaurant_id)
        REFERENCES Restaurant (restaurant_id) ON DELETE CASCADE,
    -- Prevent deleting a cuisine while restaurants still reference it.
    CONSTRAINT fk_serves_cuisine FOREIGN KEY (cuisine_id)
        REFERENCES Cuisine (cuisine_id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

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
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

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
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE Meal (
    restaurant_id INT NOT NULL,
    meal_name VARCHAR(200) NOT NULL,
    description TEXT,
    PRIMARY KEY (restaurant_id, meal_name),
    CONSTRAINT fk_meal_restaurant FOREIGN KEY (restaurant_id)
        REFERENCES Restaurant (restaurant_id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE Favorites_Restaurant (
    user_id INT NOT NULL,
    restaurant_id INT NOT NULL,
    PRIMARY KEY (user_id, restaurant_id),
    CONSTRAINT fk_favorite_restaurant_user FOREIGN KEY (user_id)
        REFERENCES `User` (user_id) ON DELETE CASCADE,
    CONSTRAINT fk_favorite_restaurant_restaurant FOREIGN KEY (restaurant_id)
        REFERENCES Restaurant (restaurant_id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE Review_Photo (
    review_id INT NOT NULL,
    -- Bound the URL length because it participates in the primary key.
    -- Binary collation preserves case distinctions in URL paths.
    review_photo_url VARCHAR(512) CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL,
    PRIMARY KEY (review_id, review_photo_url),
    CONSTRAINT fk_review_photo_review FOREIGN KEY (review_id)
        REFERENCES Review (review_id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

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
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;


-- Implementation notes:
-- 1. Derive average ratings, review counts, favorite counts, and distance in queries.
-- 2. These foreign keys do NOT enforce that every restaurant has a cuisine.
--    Enforce restaurant creation with at least one Serves row, and prevent
--    removal of its last cuisine, through a controlled workflow.
-- 3. Review edit/delete authorization belongs in the application or a controlled
--    database access layer; a user_id foreign key does not check the acting user.
-- 4. Deleting a User also deletes their reviews, photos, favorites, and submission
--    attribution rows. Restaurants and meals remain. Review this proposed policy.
-- 5. Deleting the last favorite does not delete the Meal; hide it in app queries.
-- 6. Lengths, price/day encodings, and unspecified deletion rules are draft choices.
-- 7. CHECK constraints count as ONE advanced command type for the assignment.
--    A second distinct type (such as a trigger or stored procedure) is still needed.
-- 8. This is schema only: dataset inserts, app queries, and migrations are separate.
