"""Generate db/seed.sql from the cleaned restaurant export plus synthetic
user-generated content (users, reviews, photos, meals, favorites).

Real data: Restaurant, Cuisine, Serves, Restaurant_Hours come from the OSM
Charlottesville export in data/processed/restaurants_review.csv.

Synthetic data: User, adds_restaurant, Review, Review_Photo, Restaurant_Photo,
Meal, Favorites_Restaurant, Favorites_Meal. There is no public source for this
content, so it is generated with a fixed seed for reproducibility.

The output matches db/schema.sql (the finalized Milestone 1 design).
"""

import random
import re
from datetime import date, timedelta
from pathlib import Path

import pandas as pd

ROOT = Path(__file__).resolve().parent.parent
CSV = ROOT / "data" / "processed" / "restaurants_review.csv"
OUT = ROOT / "db" / "seed.sql"

RNG = random.Random(4750)  # Fixed seed: regenerating gives identical output.

DAYS = {"Mo": 1, "Tu": 2, "We": 3, "Th": 4, "Fr": 5, "Sa": 6, "Su": 7}
DAY_ORDER = ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]

# Price tier per cuisine; a restaurant's price_range is the max tier it serves.
CUISINE_TIER = {
    # $ — quick / casual
    "burger": 1, "fries": 1, "fried_chicken": 1, "chicken": 1, "wings": 1,
    "sandwich": 1, "bagel": 1, "deli": 1, "pizza": 1, "bubble_tea": 1,
    "dessert": 1, "salad": 1, "soup": 1, "pancake": 1, "breakfast": 1,
    "fish_and_chips": 1, "noodle": 1, "hawaiian": 1,
    # $$ — everyday sit-down
    "american": 2, "mexican": 2, "chinese": 2, "thai": 2, "asian": 2,
    "vietnamese": 2, "korean": 2, "indian": 2, "mediterranean": 2, "kebab": 2,
    "turkish": 2, "middle_eastern": 2, "lebanese": 2, "afghan": 2,
    "nepalese": 2, "filipino": 2, "salvadoran": 2, "oaxacan": 2,
    "latin_american": 2, "tex-mex": 2, "southern": 2, "cajun": 2,
    "barbecue": 2, "grill": 2, "pasta": 2, "regional": 2, "ramen": 2,
    "fish": 2,
    # $$$ — pricier / specialty
    "italian": 3, "japanese": 3, "sushi": 3, "peruvian": 3, "spanish": 3,
    "tapas": 3, "seafood": 3,
    # $$$$ — fine dining
    "steak_house": 4, "steak": 4, "french": 4, "fondue": 4,
}

# Dish pools by cuisine for synthetic Meal rows.
DISHES = {
    "pizza": ["Margherita Pizza", "Pepperoni Pizza", "White Pie", "Calzone"],
    "burger": ["Classic Cheeseburger", "Bacon Burger", "Veggie Burger"],
    "mexican": ["Carne Asada Tacos", "Chicken Burrito", "Cheese Quesadilla",
                "Chips and Guac"],
    "chinese": ["General Tso's Chicken", "Lo Mein", "Dumplings", "Fried Rice"],
    "thai": ["Pad Thai", "Green Curry", "Tom Yum Soup", "Mango Sticky Rice"],
    "sushi": ["Spicy Tuna Roll", "California Roll", "Salmon Nigiri", "Dragon Roll"],
    "italian": ["Spaghetti Carbonara", "Chicken Parmesan", "Lasagna", "Tiramisu"],
    "indian": ["Chicken Tikka Masala", "Palak Paneer", "Garlic Naan", "Samosa"],
    "american": ["Buffalo Wings", "Mac and Cheese", "BLT Sandwich", "Cobb Salad"],
    "steak_house": ["Ribeye Steak", "Filet Mignon", "New York Strip"],
    "southern": ["Fried Chicken", "Shrimp and Grits", "Cornbread"],
    "barbecue": ["Pulled Pork Platter", "Brisket", "Baby Back Ribs"],
    "sandwich": ["Italian Sub", "Turkey Club", "Grilled Cheese"],
    "seafood": ["Fish and Chips", "Crab Cakes", "Lobster Roll"],
    "vietnamese": ["Pho", "Banh Mi", "Spring Rolls"],
    "korean": ["Bibimbap", "Bulgogi", "Korean Fried Chicken"],
    "mediterranean": ["Chicken Shawarma", "Falafel Plate", "Hummus"],
    "japanese": ["Chicken Ramen", "Chicken Katsu", "Gyoza"],
    "dessert": ["Chocolate Cake", "Cheesecake", "Ice Cream Sundae"],
    "breakfast": ["Pancake Stack", "Eggs Benedict", "Breakfast Burrito"],
}
GENERIC_DISHES = ["House Special", "Chef's Platter", "Daily Soup", "Side Salad"]

REVIEW_TITLES = [
    "Great spot!", "Will come back", "Solid meal", "A bit overrated",
    "Hidden gem", "Disappointing", "Fantastic service", "Good value",
    "My new favorite", "Just okay", "Loved it", "Not worth the wait",
    "Cozy atmosphere", "Fresh and tasty", "Slow service",
]
REVIEW_BODIES = [
    "The food came out fast and everything was fresh. Highly recommend.",
    "Portions were generous and the staff was friendly. Will return.",
    "Decent food but the wait was longer than expected.",
    "One of the best meals I've had in Charlottesville.",
    "Flavors were a little bland for my taste, but the service made up for it.",
    "Great atmosphere for a casual dinner with friends.",
    "Prices are fair for the quality. Parking can be tricky.",
    "Came here on a recommendation and was not disappointed.",
    "The place was packed, so clearly locals love it.",
    "Would have given five stars if the order came out correct.",
    "",  # Body is optional; some reviews have none.
    "",
]
FIRST = ["alex", "jordan", "taylor", "sam", "casey", "jamie", "morgan", "riley",
         "drew", "quinn", "avery", "parker", "reese", "skyler", "hayden",
         "cameron", "devin", "emerson", "finley", "harper", "kendall", "logan",
         "noah", "olivia", "mia", "liam", "ethan", "ava", "sophia", "lucas"]
LAST = ["smith", "lee", "garcia", "patel", "nguyen", "brown", "wilson", "kim",
        "davis", "lopez", "clark", "hall", "young", "king", "wright", "scott",
        "green", "baker", "adams", "nelson"]


def esc(value):
    """Return a SQL literal for a Python value (NULL, number, or quoted str)."""
    if value is None or value == "":
        return "NULL"
    if isinstance(value, (int, float)):
        return str(value)
    return "'" + str(value).replace("\\", "\\\\").replace("'", "''") + "'"


def norm_time(hhmm):
    """Normalize an OSM time token to HH:MM:SS within [00:00, 24:00)."""
    h, m = hhmm.split(":")
    h, m = int(h), int(m)
    h %= 24  # 24:00 -> 00:00, 26:00 -> 02:00 (next-day close).
    return f"{h:02d}:{m:02d}:00"


def parse_hours(raw):
    """Parse an OSM opening_hours string into {day_num: (open, close)}.

    Per the design we keep one shift per day (no split shifts): the first
    time range listed for that day wins. Closed days ('off' or absent) get
    no entry. '24/7' maps to 00:00:00-23:59:59 on every day.
    """
    raw = str(raw).strip()
    result = {}
    if not raw:
        return result
    if raw == "24/7":
        return {d: ("00:00:00", "23:59:59") for d in range(1, 8)}

    # Split rules on ';' and on commas that separate rules (digit , Day...).
    raw = re.sub(r"(?<=\d)\s*,\s*(?=(?:Mo|Tu|We|Th|Fr|Sa|Su)\b)", ";", raw)
    for rule in raw.split(";"):
        rule = rule.strip()
        if not rule:
            continue
        m = re.match(
            r"^((?:Mo|Tu|We|Th|Fr|Sa|Su)(?:[-,](?:Mo|Tu|We|Th|Fr|Sa|Su))*)?\s*(.*)$",
            rule,
        )
        dayspec, timespec = m.group(1), m.group(2).strip()
        days = expand_days(dayspec)
        if timespec.lower() == "off" or not timespec:
            continue
        first = timespec.split(",")[0].strip()  # First shift only.
        tm = re.match(r"^(\d{1,2}:\d{2})-(\d{1,2}:\d{2})$", first)
        if not tm:
            continue
        o, c = norm_time(tm.group(1)), norm_time(tm.group(2))
        for d in days:
            result.setdefault(d, (o, c))  # Keep earliest rule for the day.
    return result


def expand_days(dayspec):
    """Expand a day spec like 'Mo-Fr' or 'Mo,Sa' into day numbers 1-7.

    A missing day spec means the rule applies to every day.
    """
    if not dayspec:
        return list(range(1, 8))
    days = set()
    for part in dayspec.split(","):
        if "-" in part:
            a, b = part.split("-")
            i, j = DAY_ORDER.index(a), DAY_ORDER.index(b)
            seq = DAY_ORDER[i:j + 1] if i <= j else DAY_ORDER[i:] + DAY_ORDER[:j + 1]
            for d in seq:
                days.add(DAYS[d])
        else:
            days.add(DAYS[part])
    return sorted(days)


def price_for(cuisines):
    """Max price tier across a restaurant's cuisines (default $$)."""
    tiers = [CUISINE_TIER.get(c, 2) for c in cuisines]
    return max(tiers) if tiers else 2


def clean_zip(z):
    z = str(z).strip()
    if not z:
        return "22903"  # Central Charlottesville default for missing ZIPs.
    return z.split("-")[0][:5]  # Strip ZIP+4.


def main():
    df = pd.read_csv(CSV, dtype=str).fillna("")

    restaurants = []  # (rid, name, street, city, state, zip, phone, lat, lon, price, cuisines, hours)
    rid = 0
    for _, r in df.iterrows():
        name = r["name"].strip()
        street = r["street"].strip()
        if not name or not street:
            continue  # NOT NULL columns; drop rows missing name or street.
        rid += 1
        cuisines = [c.strip() for c in r["cuisine"].split(";") if c.strip()]
        restaurants.append({
            "id": rid,
            "name": name,
            "street": street + (f" {r['unit'].strip()}" if r["unit"].strip() else ""),
            "city": r["city"].strip() or "Charlottesville",
            "state": r["state"].strip() or "VA",
            "zip": clean_zip(r["zip_code"]),
            "phone": r["phone"].strip().split(";")[0].strip() or None,
            "lat": round(float(r["latitude"]), 6),
            "lon": round(float(r["longitude"]), 6),
            "price": price_for(cuisines),
            "cuisines": cuisines or ["american"],  # Every restaurant needs >=1.
            "hours": parse_hours(r["opening_hours"]),
        })

    # Cuisine master list.
    cuisine_ids = {}
    for rec in restaurants:
        for c in rec["cuisines"]:
            if c not in cuisine_ids:
                cuisine_ids[c] = len(cuisine_ids) + 1

    # --- Synthetic users ---
    n_users = 60
    users = []
    seen = set()
    for uid in range(1, n_users + 1):
        while True:
            uname = f"{RNG.choice(FIRST)}_{RNG.choice(LAST)}{RNG.randint(1, 99)}"
            if uname not in seen:
                seen.add(uname)
                break
        # Realistic-looking bcrypt hash (not a real credential).
        h = "$2b$12$" + "".join(RNG.choice(
            "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789./")
            for _ in range(53))
        users.append((uid, uname, h))

    def rand_date(start_days_ago=730):
        base = date(2026, 10, 1)
        return base - timedelta(days=RNG.randint(0, start_days_ago))

    # --- adds_restaurant: ~35% of restaurants were user-submitted ---
    adds = []
    for rec in restaurants:
        if RNG.random() < 0.35:
            adds.append((rec["id"], RNG.randint(1, n_users), rand_date()))

    # --- Reviews ---
    reviews = []  # (review_id, uid, rid, rating, date, title, body)
    review_photos = []  # (review_id, url)
    review_id = 0
    for rec in restaurants:
        n = RNG.choices([0, 1, 2, 3, 4, 5, 6, 8], weights=[3, 6, 8, 7, 5, 4, 2, 1])[0]
        for _ in range(n):
            review_id += 1
            uid = RNG.randint(1, n_users)
            rating = RNG.choices([1, 2, 3, 4, 5], weights=[4, 7, 15, 35, 39])[0]
            title = RNG.choice(REVIEW_TITLES)
            body = RNG.choice(REVIEW_BODIES) or None
            reviews.append((review_id, uid, rec["id"], rating, rand_date(400),
                            title, body))
            for k in range(RNG.choices([0, 1, 2, 3], weights=[6, 3, 2, 1])[0]):
                review_photos.append((
                    review_id,
                    f"https://cdn.example.com/reviews/{review_id}_{k}.jpg"))

    # --- Restaurant photos ---
    restaurant_photos = []  # (photo_id, uid, rid, url, caption, date)
    photo_id = 0
    captions = ["Front entrance", "Our table", "The patio", None,
                "Dessert!", "Daily special", None, "Great view"]
    for rec in restaurants:
        for _ in range(RNG.choices([0, 1, 2], weights=[5, 4, 2])[0]):
            photo_id += 1
            restaurant_photos.append((
                photo_id, RNG.randint(1, n_users), rec["id"],
                f"https://cdn.example.com/restaurants/{rec['id']}_{photo_id}.jpg",
                RNG.choice(captions), rand_date(500)))

    # --- Meals (weak entity: restaurant_id + meal_name) ---
    meals = []  # (rid, meal_name)
    for rec in restaurants:
        pool = []
        for c in rec["cuisines"]:
            pool += DISHES.get(c, [])
        pool += GENERIC_DISHES
        pool = list(dict.fromkeys(pool))  # Dedupe, keep order.
        k = min(len(pool), RNG.choices([0, 1, 2, 3, 4], weights=[3, 4, 5, 4, 2])[0])
        for name in RNG.sample(pool, k) if k else []:
            meals.append((rec["id"], name))

    # --- Favorites ---
    fav_restaurant = set()
    for uid in range(1, n_users + 1):
        picks = RNG.sample(restaurants, RNG.randint(0, 8))
        for rec in picks:
            fav_restaurant.add((uid, rec["id"]))

    # Every Meal exists because a user favorited it: guarantee >=1 favorite.
    fav_meal = set()
    for (mrid, mname) in meals:
        fav_meal.add((RNG.randint(1, n_users), mrid, mname))
    # Extra meal favorites for popularity ranking.
    for _ in range(len(meals)):
        mrid, mname = RNG.choice(meals)
        fav_meal.add((RNG.randint(1, n_users), mrid, mname))

    # ------------------------------------------------------------------
    write_sql(cuisine_ids, restaurants, users, adds, reviews, review_photos,
              restaurant_photos, meals, fav_restaurant, fav_meal)

    print(f"restaurants {len(restaurants)}  cuisines {len(cuisine_ids)}  "
          f"users {len(users)}  adds {len(adds)}  reviews {len(reviews)}  "
          f"review_photos {len(review_photos)}  rest_photos {len(restaurant_photos)}  "
          f"meals {len(meals)}  fav_rest {len(fav_restaurant)}  "
          f"fav_meal {len(fav_meal)}")


def write_sql(cuisine_ids, restaurants, users, adds, reviews, review_photos,
              restaurant_photos, meals, fav_restaurant, fav_meal):
    out = []
    w = out.append
    w("-- Seed data for the Charlottesville restaurant review app.")
    w("-- Real restaurant/cuisine/hours data: OSM Charlottesville export.")
    w("-- User-generated content (users, reviews, photos, meals, favorites)")
    w("-- is synthetic, generated by scripts/generate_seed.py (seed=4750).")
    w("")
    w("SET FOREIGN_KEY_CHECKS = 0;")
    w("SET NAMES utf8mb4;")
    w("")

    def block(title, header, rows):
        w(f"-- {title}")
        if not rows:
            w("")
            return
        w(header)
        for i, row in enumerate(rows):
            sep = ";" if i == len(rows) - 1 else ","
            w(f"  ({row}){sep}")
        w("")

    block("Users", "INSERT INTO `User` (user_id, username, password_hash) VALUES",
          [f"{u}, {esc(name)}, {esc(h)}" for (u, name, h) in users])

    block("Restaurants",
          "INSERT INTO Restaurant (restaurant_id, name, street, city, state, "
          "zip_code, phone, latitude, longitude, price_range) VALUES",
          [f"{r['id']}, {esc(r['name'])}, {esc(r['street'])}, {esc(r['city'])}, "
           f"{esc(r['state'])}, {esc(r['zip'])}, {esc(r['phone'])}, "
           f"{r['lat']}, {r['lon']}, {r['price']}" for r in restaurants])

    block("Cuisines",
          "INSERT INTO Cuisine (cuisine_id, cuisine_name) VALUES",
          [f"{cid}, {esc(name)}" for name, cid in cuisine_ids.items()])

    serves = []
    for r in restaurants:
        for c in r["cuisines"]:
            serves.append(f"{r['id']}, {cuisine_ids[c]}")
    block("Serves (restaurant <-> cuisine)",
          "INSERT INTO Serves (restaurant_id, cuisine_id) VALUES", serves)

    block("adds_restaurant (user-submitted restaurants)",
          "INSERT INTO adds_restaurant (restaurant_id, user_id, add_date) VALUES",
          [f"{rid}, {uid}, {esc(d.isoformat())}" for (rid, uid, d) in adds])

    hours = []
    for r in restaurants:
        for day, (o, c) in sorted(r["hours"].items()):
            hours.append(f"{r['id']}, {day}, {esc(o)}, {esc(c)}")
    block("Restaurant_Hours",
          "INSERT INTO Restaurant_Hours (restaurant_id, day_of_week, open_time, "
          "close_time) VALUES", hours)

    block("Reviews",
          "INSERT INTO Review (review_id, user_id, restaurant_id, rating, "
          "review_date, title, body) VALUES",
          [f"{rvid}, {uid}, {rid}, {rating}, {esc(d.isoformat())}, "
           f"{esc(title)}, {esc(body)}"
           for (rvid, uid, rid, rating, d, title, body) in reviews])

    block("Review_Photo",
          "INSERT INTO Review_Photo (review_id, review_photo_url) VALUES",
          [f"{rvid}, {esc(url)}" for (rvid, url) in review_photos])

    block("Restaurant_Photo",
          "INSERT INTO Restaurant_Photo (photo_id, user_id, restaurant_id, "
          "photo_url, caption, upload_date) VALUES",
          [f"{pid}, {uid}, {rid}, {esc(url)}, {esc(cap)}, {esc(d.isoformat())}"
           for (pid, uid, rid, url, cap, d) in restaurant_photos])

    block("Meal (weak entity)",
          "INSERT INTO Meal (restaurant_id, meal_name) VALUES",
          [f"{rid}, {esc(name)}" for (rid, name) in meals])

    block("Favorites_Restaurant",
          "INSERT INTO Favorites_Restaurant (user_id, restaurant_id) VALUES",
          [f"{uid}, {rid}" for (uid, rid) in sorted(fav_restaurant)])

    block("Favorites_Meal",
          "INSERT INTO Favorites_Meal (user_id, restaurant_id, meal_name) VALUES",
          [f"{uid}, {rid}, {esc(name)}"
           for (uid, rid, name) in sorted(fav_meal)])

    w("SET FOREIGN_KEY_CHECKS = 1;")
    w("")
    OUT.write_text("\n".join(out), encoding="utf-8")


if __name__ == "__main__":
    main()
