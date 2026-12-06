"""Cville Eats - minimal local Flask app.

All SQL in this file is hand-written and copied from db/queries.sql.
PyMySQL is a driver: it sends these statements to MySQL unchanged and
substitutes only the %s parameter values. Nothing generates SQL.
"""

import os

import pymysql
from dotenv import load_dotenv
from flask import Flask, abort, render_template,request,flash, redirect,session
import bcrypt
import datetime 





load_dotenv()

app = Flask(__name__)
app.secret_key = "secret"


def get_conn():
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
    """Run a SELECT and return all rows. Params are bound, never interpolated."""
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



# --- SQL (from db/queries.sql, @vars replaced by %s) ---------------------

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
Where username = %s
"""

SEARCH_RES= """
SELECT restaurant_id, name, city, price_range 
from Restaurant
Where name LIKE %s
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

SQL_REVIEWS = """
SELECT rv.user_id, rv.review_id, u.username, rv.rating, rv.review_date, rv.title, rv.body
FROM Review rv JOIN `User` u ON u.user_id = rv.user_id
WHERE rv.restaurant_id = %s
ORDER BY rv.review_date DESC, rv.review_id DESC
"""

INSERT_USER= """
Insert into User (username,password_hash)
Values (%s,%s)


"""
INSERT_REVIEW="""
INSERT INTO Review (user_id, restaurant_id, rating, review_date, title, body)
VALUES (%s, %s, %s, %s, %s, %s);

"""
INSERT_FAV_RES="""
INSERT INTO Favorites_Restaurant (user_id, restaurant_id)
VALUES (%s, %s);

"""
IS_FAVORITE="""
SELECT * FROM Favorites_Restaurant
WHERE user_id = %s AND restaurant_id= %s;

"""
DELETE_FAV_RES="""
DELETE FROM Favorites_Restaurant 
WHERE user_id = %s AND restaurant_id= %s;
"""
DELETE_REVIEW="""
DELETE FROM Review 
WHERE review_id = %s;
"""






# --- Routes -------------------------------------------------------------

@app.route("/", methods=["POST","GET"])
def login():
    if request.method == "POST":
            username= request.form.get("username").lower()
            password= request.form.get("password").encode("utf-8")

            check_user=query_one(SQL_USERS,(username,))
            if(check_user and bcrypt.checkpw(password,check_user["password_hash"].encode("utf-8"))):
                session["user_id"]=check_user["user_id"]
                return render_template("index.html",restaurants=query(SQL_TOP_RATED))
            else:
                 return render_template("login.html", error = "Incorrect password or Username")
    return render_template("login.html")


   
@app.route("/home")
def index():
    return render_template("index.html", restaurants=query(SQL_TOP_RATED))

@app.route("/register", methods=["POST","GET"])
def register():
    if request.method== "POST":
        username= request.form.get("username").lower()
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
def restaurants():
    if request.method== "GET":
        if(request.args.get("res_name")!= None):
            restaurants= query(SEARCH_RES,params=(request.args.get("res_name")+"%"))
            
            
            return render_template("restaurants.html", restaurants=restaurants)
        else:
            return render_template("restaurants.html", restaurants=query(SQL_ALL_RESTAURANTS))

        

        
    return render_template("restaurants.html", restaurants=query(SQL_ALL_RESTAURANTS))


@app.route("/restaurants/<int:restaurant_id>")
def restaurant_detail(restaurant_id):
    restaurant = query_one(SQL_RESTAURANT, (restaurant_id,))
    user=session.get('user_id')
    
    if user == None:
            return redirect("login.html")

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
        fav= not isFavorite,
        user=user,
    )
@app.route("/restaurants/<int:restaurant_id>/review",methods=["POST"])
def add_review(restaurant_id):
    user=session.get('user_id')
    
    if user == None:
        return redirect("login.html")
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
        return redirect("login.html")
    if request.method == "POST":
       
        query_insert(sql=INSERT_FAV_RES,params=(user,restaurant_id))
        return redirect(f"/restaurants/{restaurant_id}")



@app.route("/restaurants/<int:restaurant_id>/notfavorite",methods=["POST"])
def unfavorite(restaurant_id):
    user=session.get('user_id')
    
    
    if user == None:
        return redirect("login.html")
    if request.method == "POST":
       
        query_del(sql=DELETE_FAV_RES,params=(user,restaurant_id))
        return redirect(f"/restaurants/{restaurant_id}")
@app.route("/restaurants/<int:restaurant_id>/deletereview",methods=["POST"])
def del_review(restaurant_id):
    user=session.get('user_id')
    
    if user == None:
        return redirect("login.html")
    if request.method == "POST":
        review_id= request.form.get("review_id")
        print(review_id)

       
        query_del(sql=DELETE_REVIEW,params=(review_id))
        return redirect(f"/restaurants/{restaurant_id}")