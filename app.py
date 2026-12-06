import os

import pymysql
from dotenv import load_dotenv
from flask import Flask, abort, render_template,request,flash, redirect,session
import bcrypt
import datetime 





load_dotenv()

app = Flask(__name__)
app.secret_key = os.environ.get("SECRET_KEY", "secret")


def get_conn():
    instance_connection_name = os.environ.get("INSTANCE_CONNECTION_NAME")
    if instance_connection_name:
        return pymysql.connect(
                user=os.environ.get("DB_USER", "root"),
                password=os.environ.get("DB_PASS", ""),
                database=os.environ.get("DB_NAME", "cville_eats"),
                charset="utf8mb4",
                cursorclass=pymysql.cursors.DictCursor,
                unix_socket=f"/cloudsql/{instance_connection_name}"
        )
    else:
        return pymysql.connect(
            host=os.environ.get("DB_HOST", "127.0.0.1"),
            port=int(os.environ.get("DB_PORT", 3306)),
            user=os.environ.get("DB_USER", "root"),
            password=os.environ.get("DB_PASS", ""),
            database=os.environ.get("DB_NAME", "cville_eats"),
            charset="utf8mb4",
            cursorclass=pymysql.cursors.DictCursor,
        )


def query(sql, params=()):
    conn = get_conn()
    try:
        with conn.cursor() as cur:
            cur.execute(sql, params)
            return cur.fetchall()
    finally:
        conn.close()


def query_one(sql, params=()):
    rows = query(sql, params)
    return rows[0] if rows else None

def query_insert(sql,params=()):
    conn = get_conn()
    try:
        with conn.cursor() as cur:
            cur.execute(sql, params)
            conn.commit()
    except Exception as e:
        conn.rollback()

    finally:
        conn.close()

def call_add_restaurant(params=()):
    conn = get_conn()
    try:
        with conn.cursor() as cur:
            cur.callproc("add_restaurant_with_cuisine", params)
            cur.execute("SELECT @_add_restaurant_with_cuisine_11")
            row = cur.fetchone()
            new_id = row["@_add_restaurant_with_cuisine_11"]
            conn.commit()
            return new_id
    finally:
        conn.close()

def query_del(sql,params=()):
    conn = get_conn()
    try:
        with conn.cursor() as cur:
            cur.execute(sql, params)
            conn.commit()
    except Exception as e:
        conn.rollback()

    finally:
        conn.close()

def query_update(sql,params=()):
    conn = get_conn()
    try:
        with conn.cursor() as cur:
            cur.execute(sql, params)
            conn.commit()
    except Exception as e:
        conn.rollback()

    finally:
        conn.close()





SQL_TOP_RATED = """
SELECT r.restaurant_id, r.name,
       ROUND(AVG(rv.rating), 2) AS avg_rating, COUNT(*) AS review_count
FROM Restaurant r
JOIN Review rv ON rv.restaurant_id = r.restaurant_id
GROUP BY r.restaurant_id
HAVING review_count >= 3
ORDER BY avg_rating DESC, review_count DESC
LIMIT 10
"""
SQL_USERS ="""
SELECT * From User
Where LOWER(username) = %s
"""
SQL_USERS_BY_ID ="""
SELECT * From User
Where user_id = %s
"""
SEL_CUISINE ="""
SELECT DISTINCT cuisine_name From Cuisine
"""

SEARCH_RES= """
SELECT restaurant_id, name, city, price_range 
from Restaurant
Where name LIKE %s
"""

SEARCH_CUIS="""
SELECT Restaurant.restaurant_id, Restaurant.name, Restaurant.city, Restaurant.price_range
FROM Restaurant
JOIN Serves ON Serves.restaurant_id = Restaurant.restaurant_id
JOIN Cuisine ON Cuisine.cuisine_id = Serves.cuisine_id
WHERE Cuisine.cuisine_name LIKE %s
"""
SEARCH_BY_ALL="""
SELECT Restaurant.restaurant_id, Restaurant.name, Restaurant.city, Restaurant.price_range
FROM Restaurant
JOIN Serves ON Serves.restaurant_id = Restaurant.restaurant_id
JOIN Cuisine ON Cuisine.cuisine_id = Serves.cuisine_id
WHERE Cuisine.cuisine_name LIKE %s AND Restaurant.name like %s AND Restaurant.price_range = %s
"""
SEARCH_PRICE="""
SELECT Restaurant.restaurant_id, Restaurant.name, Restaurant.city, Restaurant.price_range
FROM Restaurant
WHERE Restaurant.price_range = %s
"""

SEARCH_BY_CUIS_AND_PRICE="""
SELECT Restaurant.restaurant_id, Restaurant.name, Restaurant.city, Restaurant.price_range
FROM Restaurant
JOIN Serves ON Serves.restaurant_id = Restaurant.restaurant_id
JOIN Cuisine ON Cuisine.cuisine_id = Serves.cuisine_id
WHERE Cuisine.cuisine_name LIKE %s AND Restaurant.price_range = %s
"""
SEARCH_BY_RES_AND_CUIS="""
SELECT Restaurant.restaurant_id, Restaurant.name, Restaurant.city, Restaurant.price_range
FROM Restaurant
JOIN Serves ON Serves.restaurant_id = Restaurant.restaurant_id
JOIN Cuisine ON Cuisine.cuisine_id = Serves.cuisine_id
WHERE Cuisine.cuisine_name LIKE %s AND Restaurant.name like %s
"""
SEARCH_BY_RES_AND_PRICE="""
SELECT Restaurant.restaurant_id, Restaurant.name, Restaurant.city, Restaurant.price_range
FROM Restaurant
JOIN Serves ON Serves.restaurant_id = Restaurant.restaurant_id
JOIN Cuisine ON Cuisine.cuisine_id = Serves.cuisine_id
WHERE Restaurant.name like %s AND Restaurant.price_range = %s
"""



SQL_ALL_RESTAURANTS = """
SELECT restaurant_id, name, city, price_range
FROM Restaurant
ORDER BY name
"""

SQL_RESTAURANT = """
SELECT r.*,
       ROUND((SELECT AVG(rating) FROM Review WHERE restaurant_id = r.restaurant_id), 2) AS avg_rating,
       (SELECT COUNT(*) FROM Review WHERE restaurant_id = r.restaurant_id) AS review_count,
       (SELECT COUNT(*) FROM Favorites_Restaurant WHERE restaurant_id = r.restaurant_id) AS favorite_count
FROM Restaurant r
WHERE r.restaurant_id = %s
"""

SQL_CUISINES = """
SELECT c.cuisine_name
FROM Serves s JOIN Cuisine c ON c.cuisine_id = s.cuisine_id
WHERE s.restaurant_id = %s
ORDER BY c.cuisine_name
"""

SQL_HOURS = """
SELECT day_of_week, open_time, close_time
FROM Restaurant_Hours
WHERE restaurant_id = %s
ORDER BY day_of_week """

SQL_MEALS = """
SELECT meal_name, description
FROM Meal
WHERE restaurant_id = %s
"""

SQL_REVIEWS = """
SELECT rv.user_id, rv.review_id, u.username, rv.rating, rv.review_date, rv.title, rv.body
FROM Review rv JOIN `User` u ON u.user_id = rv.user_id
WHERE rv.restaurant_id = %s
ORDER BY rv.review_date DESC, rv.review_id DESC
"""

SQL_PHOTOS = """
SELECT rp.photo_id, rp.photo_url, rp.caption, rp.upload_date, u.username, u.user_id
FROM Restaurant_Photo rp JOIN `User` u ON u.user_id = rp.user_id
WHERE rp.restaurant_id = %s
ORDER BY rp.upload_date DESC
"""
REVIEW_PHOTOS = """
SELECT rp.review_id, rp.review_photo_url
FROM Review_Photo rp JOIN Review r ON rp.review_id = r.review_id
where r.restaurant_id = %s
"""

INSERT_PHOTOS = """
INSERT INTO Restaurant_Photo (user_id, restaurant_id, photo_url, caption, upload_date)
VALUES (%s, %s, %s, %s, %s)
"""

ADDED_BY= """
SELECT u.username, ar.add_date
FROM adds_restaurant ar JOIN `User` u ON u.user_id = ar.user_id
WHERE ar.restaurant_id = %s
"""

INSERT_USER= """
Insert into User (username,password_hash)
Values (%s,%s)


"""
INSERT_REVIEW="""
INSERT INTO Review (user_id, restaurant_id, rating, review_date, title, body)
VALUES (%s, %s, %s, %s, %s, %s);

"""
USER_FAV_RES="""SELECT r.restaurant_id, r.name, r.city, r.price_range
FROM Favorites_Restaurant f JOIN Restaurant r ON r.restaurant_id = f.restaurant_id
WHERE f.user_id = %s ORDER BY r.name;
"""

INSERT_FAV_RES="""
INSERT INTO Favorites_Restaurant (user_id, restaurant_id)
VALUES (%s, %s);

"""

INSERT_REVIEW_PHOTO="""
INSERT INTO Review_Photo (review_id, review_photo_url)
VALUES(%s, %s);
"""

IS_FAVORITE="""
SELECT * FROM Favorites_Restaurant
WHERE user_id = %s AND restaurant_id= %s;
"""

IS_MY_REVIEW="""
SELECT * FROM Review
WHERE review_id = %s AND user_id = %s

"""
MY_MEALS="""
SELECT meal_name FROM Favorites_Meal
WHERE user_id = %s AND restaurant_id = %s;
"""


DELETE_FAV_RES="""
DELETE FROM Favorites_Restaurant 
WHERE user_id = %s AND restaurant_id= %s;
"""

DELETE_PHOTO="""
DELETE FROM Restaurant_Photo
WHERE photo_id = %s AND user_id = %s
"""

DELETE_REVIEW="""
DELETE FROM Review 
WHERE review_id = %s;
"""

UPDATE_USERNAME="""
UPDATE User
Set username= %s
Where user_id = %s

"""
UPDATE_PASS="""
UPDATE User
Set password_hash= %s
Where user_id = %s

"""

INSERT_FAV_MEAL="""
INSERT INTO Favorites_Meal (user_id, restaurant_id, meal_name)
VALUES (%s, %s, %s)
"""

DELETE_FAV_MEAL="""
DELETE FROM Favorites_Meal 
WHERE user_id = %s AND restaurant_id= %s AND meal_name = %s;
"""


@app.route("/", methods=["POST","GET"])

def login():
    if request.method == "POST":
            username= request.form.get("username")
            password= request.form.get("password").encode("utf-8")

            check_user=query_one(SQL_USERS,(username.lower(),))
            if(check_user and bcrypt.checkpw(password,check_user["password_hash"].encode("utf-8"))):
                session["user_id"]=check_user["user_id"]
                return render_template("index.html",restaurants=query(SQL_TOP_RATED))
            else:
                 return render_template("login.html", error = "Incorrect password or Username")
    return render_template("login.html")


@app.route("/home")
def index():
    return render_template("index.html", restaurants=query(SQL_TOP_RATED))

@app.route("/logout", methods=["POST"])
def logout():
    session.clear()
    return redirect("/")

@app.route("/register", methods=["POST","GET"])
def register():
    if request.method== "POST":
        username= request.form.get("username")
        password= request.form.get("password")
        user_Taken=query_one(SQL_USERS,(username,))
        if user_Taken:
            

            return render_template("register.html", error= "Username already exists please try something different")
        else:
            hash= bcrypt.hashpw(password.encode("utf-8"),bcrypt.gensalt())
            query_insert(INSERT_USER,(username,hash))


            return render_template("register.html", success= "User added return to Login")


    return render_template("register.html", restaurants=query(SQL_TOP_RATED))


@app.route("/restaurants", methods=["GET"])
def restaurants(cost = None, cuisine = None, restaurant= None):
    cuisines=query(SEL_CUISINE)
    print(request.args.get("res_name"))
    print(request.args.get("cost"))
    print(request.args.get("cuisine"))
    if request.method== "GET":
        if(request.args.get("res_name")!= None and request.args.get("res_name") != ''):
    
                if(request.args.get("cuisine") != None and request.args.get("cuisine") != ''):
                    if(request.args.get("cost")!= None and request.args.get("cost") != ''):
                            restaurants = query(SEARCH_BY_ALL, params=(request.args.get("cuisine"),request.args.get("res_name")+"%",request.args.get("cost")))
                            return render_template("restaurants.html", restaurants = restaurants,cuisines=cuisines)
                    else:
                        restaurants = query(SEARCH_BY_RES_AND_CUIS, params=(request.args.get("cuisine"),request.args.get("res_name")+"%",))
                        return render_template("restaurants.html", restaurants = restaurants,cuisines=cuisines)
                         
                elif (request.args.get("cost")!= None and request.args.get("cost") != ''):
                    restaurants = query(SEARCH_BY_RES_AND_PRICE, params=(request.args.get("res_name")+"%",request.args.get("cost")))
                    return render_template("restaurants.html", restaurants = restaurants,cuisines=cuisines)
                else:
                    restaurants= query(SEARCH_RES,params=(request.args.get("res_name")+"%"))
                    return render_template("restaurants.html", restaurants=restaurants,cuisines=cuisines)
        elif(request.args.get("cuisine") != None and request.args.get("cuisine") != ''):
                if(request.args.get("cost")!= None and request.args.get("cost") != ''):
                    restaurants = query(SEARCH_BY_CUIS_AND_PRICE, params=(request.args.get("cuisine"),request.args.get("cost")))
                    return render_template("restaurants.html", restaurants = restaurants,cuisines=cuisines)

                     
                else:
                    restaurants = query(SEARCH_CUIS, params=(request.args.get("cuisine"),))
                    
                    return render_template("restaurants.html", restaurants = restaurants,cuisines=cuisines)
        elif (request.args.get("cost")!= None and request.args.get("cost") != ''):
            restaurants = query(SEARCH_PRICE, params=(request.args.get("cost"),))
            return render_template("restaurants.html", restaurants = restaurants,cuisines=cuisines)
        else:
            restaurants= query(SQL_ALL_RESTAURANTS)
            return render_template("restaurants.html", restaurants=restaurants,cuisines=cuisines)
        
    
     
            
        


            
        

        

     


@app.route("/restaurants/<int:restaurant_id>")
def restaurant_detail(restaurant_id):
    restaurant = query_one(SQL_RESTAURANT, (restaurant_id,))
    user=session.get('user_id')
    
    if user == None:
            return redirect("/")

    if restaurant is None:
        abort(404)
    favorite=query_one(sql=IS_FAVORITE,params=(user,restaurant_id))
    isFavorite=False
    if(favorite != None):
        isFavorite= True
    return render_template(
        "detail.html",
        restaurant=restaurant,
        cuisines=query(SQL_CUISINES, (restaurant_id,)),
        reviews=query(SQL_REVIEWS, (restaurant_id,)),
        hours=query(SQL_HOURS,(restaurant_id,)),
        meals=query(SQL_MEALS, (restaurant_id,)),
        added_by=query_one(ADDED_BY, (restaurant_id,)),
        my_meals=query(MY_MEALS,(user, restaurant_id)),
        photos=query(SQL_PHOTOS, (restaurant_id,)),
        review_photos=query(REVIEW_PHOTOS, (restaurant_id,)),
        fav= not isFavorite,
        user=user,
    )

@app.route("/restaurants/new", methods=["GET", "POST"])
def add_restaurant():
    user = session.get('user_id')
    if user:
        if request.method == "POST":
            name=request.form.get("name")
            street=request.form.get("street")
            city=request.form.get("city")
            state=request.form.get("state")
            zip_code=request.form.get("zip_code")
            phone=request.form.get("phone")
            phone = phone or None
            latitude=request.form.get("latitude")
            longitude=request.form.get("longitude")
            price_range=request.form.get("price_range")
            cuisine=request.form.get("cuisine")
            params = (name,street,city,state,zip_code, phone, latitude, longitude, price_range, cuisine,user,None)
            try:
                new_id = call_add_restaurant(params)
                return redirect(f"/restaurants/{new_id}")
            except Exception:
                return render_template('add_restaurant.html', cuisine=query(SEL_CUISINE),error="Couldn't add that restaurant. It may already exist")
        return render_template("add_restaurant.html", cuisines = query(SEL_CUISINE))
    return redirect('/')
        

@app.route("/restaurants/<int:restaurant_id>/review",methods=["POST"])
def add_review(restaurant_id):
    user=session.get('user_id')
    
    if user == None:
        return redirect("/")
    if request.method == "POST":
        review_date=datetime.date.today()
        title=request.form.get("title")
        body=request.form.get("body")
        rating=request.form.get("rating")
        query_insert(sql=INSERT_REVIEW,params=(user,restaurant_id,rating,review_date,title,body))
        return redirect(f"/restaurants/{restaurant_id}")

@app.route("/restaurants/<int:restaurant_id>/favorite",methods=["POST"])
def add_favorite(restaurant_id):
    user=session.get('user_id')
    
    if user == None:
        return redirect("/")
    if request.method == "POST":
       
        query_insert(sql=INSERT_FAV_RES,params=(user,restaurant_id))
        return redirect(f"/restaurants/{restaurant_id}")



@app.route("/restaurants/<int:restaurant_id>/notfavorite",methods=["POST"])
def unfavorite(restaurant_id):
    user=session.get('user_id')
    
    
    if user == None:
        return redirect("/")
    if request.method == "POST":
       
        query_del(sql=DELETE_FAV_RES,params=(user,restaurant_id))
        return redirect(f"/restaurants/{restaurant_id}")
@app.route("/restaurants/<int:restaurant_id>/deletereview",methods=["POST"])
def del_review(restaurant_id):
    user=session.get('user_id')
    
    if user == None:
        return redirect("/")
    if request.method == "POST":
        review_id= request.form.get("review_id")
        print(review_id)

       
        query_del(sql=DELETE_REVIEW,params=(review_id))
        return redirect(f"/restaurants/{restaurant_id}")
    
@app.route("/profile",methods=["GET","POST"])
def profile():
    user=session.get('user_id')
        
    if user == None:
            return redirect("/")
    user_info=query_one(sql=SQL_USERS_BY_ID,params=(user))
    user_favorite_restraunts=query(sql=USER_FAV_RES,params=(user))
    
    
    return render_template("profile.html", user_info=user_info,restaurants=user_favorite_restraunts)
@app.route("/profile/update_username",methods=["GET","POST"])
def update_username():
    user=session.get('user_id')
        
    if user == None:
            return redirect("/")
    user_info=query_one(sql=SQL_USERS_BY_ID,params=(user))
    user_favorite_restraunts=query(sql=USER_FAV_RES,params=(user))
    
    if request.method== "POST":
        new_name= request.form.get("username")
        user_Taken=query_one(SQL_USERS,(new_name,))
        if user_Taken:
            return render_template("profile.html", user_info=user_info,restaurants=user_favorite_restraunts,error="Username Taken try again")
        print(new_name)
        query_update(sql=UPDATE_USERNAME,params=(new_name,user))
        return redirect("/profile")
    

    
    
@app.route("/profile/update_password",methods=["GET","POST"])
def update_password():
    user=session.get('user_id')
        
    if user == None:
            return redirect("/")
    user_info=query_one(sql=SQL_USERS_BY_ID,params=(user))
    user_favorite_restraunts=query(sql=USER_FAV_RES,params=(user))
    
    if request.method== "POST":
        new_pass= request.form.get("password")
        hash= bcrypt.hashpw(new_pass.encode("utf-8"),bcrypt.gensalt())
            
        
         
       
        query_update(sql=UPDATE_PASS,params=(hash,user))
        return redirect("/profile")
    

@app.route("/restaurants/<int:restaurant_id>/meals/favorite",methods=["POST"])
def add_favorite_meal(restaurant_id):
    user=session.get('user_id')
    meal_name = request.form.get("meal_name")
    if user == None:
        return redirect("/")
    if request.method == "POST":
       
        query_insert(sql=INSERT_FAV_MEAL,params=(user,restaurant_id,meal_name))
        return redirect(f"/restaurants/{restaurant_id}")


@app.route("/restaurants/<int:restaurant_id>/meals/unfavorite",methods=["POST"])
def del_favorite_meal(restaurant_id):
    user=session.get('user_id')
    meal_name = request.form.get("meal_name")
    if user == None:
        return redirect("/")
    if request.method == "POST":
       
        query_del(sql=DELETE_FAV_MEAL,params=(user,restaurant_id,meal_name))

        return redirect(f"/restaurants/{restaurant_id}")

@app.route("/restaurants/<int:restaurant_id>/photos", methods = ["POST"])
def add_photo(restaurant_id):
    user=session.get('user_id')
    photo_url = request.form.get('photo_url')
    caption = request.form.get('caption')
    caption = caption or None
    if not photo_url or not user or not photo_url.startswith(('http://', 'https://')):
        return redirect("/")
    query_insert(sql=INSERT_PHOTOS,params=(user,restaurant_id,photo_url,caption,datetime.date.today()))
    return redirect(f"/restaurants/{restaurant_id}")


@app.route("/restaurants/<int:restaurant_id>/photos/delete", methods = ["POST"])
def delete_photo(restaurant_id):
    user=session.get('user_id')
    photo_id = request.form.get("photo_id")
    if not user or not photo_id:
        return redirect("/")

    query_del(sql=DELETE_PHOTO, params=(photo_id, user))
    return redirect(f"/restaurants/{restaurant_id}")


@app.route("/restaurants/<int:restaurant_id>/reviews/<int:review_id>/photo", methods = ["POST"])
def add_photo_review(restaurant_id, review_id):
    user=session.get('user_id')
    photo_url = request.form.get("photo_url")
    if not user or not photo_url or not photo_url.startswith(('http://', 'https://')):
        return redirect("/")
    mine = query_one(sql=IS_MY_REVIEW, params=(review_id, user))
    if not mine:
        return redirect(f"/restaurants/{restaurant_id}")
    query_insert(sql=INSERT_REVIEW_PHOTO, params=(review_id, photo_url))

    return redirect(f"/restaurants/{restaurant_id}")