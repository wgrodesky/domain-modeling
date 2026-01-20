DROP TABLE IF EXISTS contacts;
DROP TABLE IF EXISTS companies;
DROP TABLE IF EXISTS activity_logs;
DROP TABLE IF EXISTS salespersons;

CREATE TABLE contacts (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  first_name TEXT,
  last_name TEXT,
  email TEXT,
  phone_number INTEGER,
  company_id INTEGER
);

CREATE TABLE companies (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  title TEXT
);

CREATE TABLE activity_logs (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  company_id INTEGER,
  contact_id INTEGER,
  form TEXT,
  date_contacted TEXT,
  notes TEXT,
  salespersons_id INTEGER
);

CREATE TABLE salespersons (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  first_name TEXT,
  last_name TEXT,
  email TEXT
);

SELECT companies.title,
  contacts.first_name,
  contacts.last_name,
  contacts.email,
  contacts.phone_number
FROM contacts INNER JOIN companies ON contacts.company_id = companies.id;