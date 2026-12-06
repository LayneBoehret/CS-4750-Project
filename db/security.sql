CREATE USER 'cville_app'@'%' IDENTIFIED BY 'CHANGE_ME';

GRANT SELECT, INSERT, UPDATE ON cville_eats.`User` TO 'cville_app'@'%';

GRANT SELECT, INSERT, DELETE ON cville_eats.Review TO 'cville_app'@'%';

GRANT SELECT, INSERT, DELETE ON cville_eats.Restaurant_Photo TO 'cville_app'@'%';

GRANT SELECT, INSERT, DELETE ON cville_eats.Favorites_Restaurant TO 'cville_app'@'%';

GRANT SELECT, INSERT, DELETE ON cville_eats.Favorites_Meal TO 'cville_app'@'%';

GRANT SELECT, INSERT ON cville_eats.Review_Photo TO 'cville_app'@'%';

GRANT SELECT ON cville_eats.Restaurant TO 'cville_app'@'%';

GRANT SELECT ON cville_eats.Cuisine TO 'cville_app'@'%';

GRANT SELECT ON cville_eats.Serves TO 'cville_app'@'%';

GRANT SELECT ON cville_eats.Meal TO 'cville_app'@'%';

GRANT SELECT ON cville_eats.Restaurant_Hours TO 'cville_app'@'%';

GRANT SELECT ON cville_eats.adds_restaurant TO 'cville_app'@'%';

GRANT EXECUTE ON PROCEDURE cville_eats.add_restaurant_with_cuisine TO 'cville_app'@'%';

-- dev privs
GRANT ALL PRIVILEGES ON cville_eats.* TO 'Layne'@'%';

GRANT ALL PRIVILEGES ON cville_eats.* TO 'Peyton'@'%';

GRANT ALL PRIVILEGES ON cville_eats.* TO 'isaac'@'%';

GRANT ALL PRIVILEGES ON cville_eats.* to 'Anthony'@'%';