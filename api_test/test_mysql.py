import mysql.connector
from dotenv import load_dotenv
import os

load_dotenv()

conn = mysql.connector.connect(
    host=os.getenv("MYSQL_API_HOST"),
    user=os.getenv("MYSQL_API_USER"),
    password=os.getenv("MYSQL_API_PASSWORD"),
    database=os.getenv("MYSQL_API_DATABASE")
)

print("MySQL connection successful!")

conn.close()
