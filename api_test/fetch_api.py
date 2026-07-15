import requests
import mysql.connector
from dotenv import load_dotenv
import os


# .env ачаалах
load_dotenv()


# MySQL connection
conn = mysql.connector.connect(
    host=os.getenv("MYSQL_API_HOST"),
    user=os.getenv("MYSQL_API_USER"),
    password=os.getenv("MYSQL_API_PASSWORD"),
    database=os.getenv("MYSQL_API_DATABASE")
)

cursor = conn.cursor()


# API endpoint
url = "https://jsonplaceholder.typicode.com/posts"

response = requests.get(url)

data = response.json()


# Insert query
sql = """
INSERT INTO posts
(id, user_id, title, body)
VALUES (%s, %s, %s, %s)
"""


for item in data:
    cursor.execute(
        sql,
        (
            item["id"],
            item["userId"],
            item["title"],
            item["body"]
        )
    )


conn.commit()

cursor.close()
conn.close()


print(f"{len(data)} records inserted successfully")
